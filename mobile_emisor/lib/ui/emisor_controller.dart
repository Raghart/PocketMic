import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/link_metrics.dart';
import '../audio/udp_audio_sender.dart';
import '../background/foreground_task_service.dart';
import 'emisor_error.dart';
import 'emisor_state.dart';

/// Lógica de conexión y grabación del emisor.
///
/// Mantiene el estado que consume la pantalla y expone las acciones que el
/// usuario puede disparar. La UI se limita a observar los cambios y componer
/// los widgets con esos datos.
class EmisorController extends ChangeNotifier {
  EmisorController({
    AudioUdpSender? sender,
    ForegroundTaskService? foregroundTask,
  }) : _sender = sender ?? AudioUdpSender(),
       _foregroundTask = foregroundTask ?? ForegroundTaskService() {
    _errorsSubscription = _sender.errors.listen(_onSenderError);
    _connectionLostSubscription = _sender.connectionLost.listen(
      (_) => _onConnectionLost(),
    );
    _linkMetricsSubscription = _sender.linkMetrics.listen(_onLinkMetrics);
    _audioLevelSubscription = _sender.audioLevel.listen(_onAudioLevel);
    _stopRequestsSubscription = _foregroundTask.stopRequests.listen(
      (_) => unawaited(closeConnection()),
    );
  }

  final AudioUdpSender _sender;
  final ForegroundTaskService _foregroundTask;
  StreamSubscription<AudioSenderException>? _errorsSubscription;
  StreamSubscription<void>? _connectionLostSubscription;
  StreamSubscription<AudioLinkMetrics>? _linkMetricsSubscription;
  StreamSubscription<double>? _audioLevelSubscription;
  StreamSubscription<void>? _stopRequestsSubscription;
  Timer? _streamingTicker;
  final Stopwatch _streamingStopwatch = Stopwatch();
  final ValueNotifier<double> _audioLevel = ValueNotifier<double>(0);

  EmisorState _state = EmisorState.disconnected;
  DiscoveredReceiver? _receiver;
  AudioLinkMetrics _linkMetrics = AudioLinkMetrics.empty;
  bool _isBusy = false;
  bool _recovering = false;
  int _recoveryGeneration = 0;
  String? _statusMessage;
  bool _statusIsError = false;
  String? _errorTitle;
  String? _alertMessage;
  bool _disposed = false;

  EmisorState get state => _state;
  bool get isBusy => _isBusy;
  String? get statusMessage => _statusMessage;

  /// Indica si `statusMessage` describe un error que debe resaltarse en rojo,
  /// aunque el estado siga siendo el inicial (por ejemplo, receptor no
  /// encontrado).
  bool get statusMessageIsError => _statusIsError;

  /// Título corto del último error; solo se muestra en estado `error`.
  String? get errorTitle => _errorTitle;

  /// Aviso secundario que la pantalla muestra en rojo sin interrumpir la
  /// navegación (por ejemplo, problemas con la notificación del servicio en
  /// primer plano). Se limpia al terminar la sesión.
  String? get alertMessage => _alertMessage;

  /// Métricas del enlace más recientes; la pantalla solo las muestra durante
  /// `streaming`.
  AudioLinkMetrics get linkMetrics => _linkMetrics;

  /// Nivel actual (0..1) del micrófono para el visualizador de audio.
  ///
  /// Se actualiza a la frecuencia de los trozos de audio y solo repinta el
  /// visual, sin reconstruir toda la pantalla. No guarda historial.
  ValueListenable<double> get audioLevel => _audioLevel;

  /// Tiempo acumulado en streaming. Se pausa durante `reconnecting` y vuelve
  /// a cero al terminar la sesión (Stop, Close connection o error).
  Duration get streamingElapsed => _streamingStopwatch.elapsed;

  bool get hasReceiver =>
      _state == EmisorState.connected ||
      _state == EmisorState.streaming ||
      _state == EmisorState.reconnecting;

  Future<void> connect() async {
    if (_state == EmisorState.searching) {
      return;
    }

    _state = EmisorState.searching;
    _statusMessage = 'Searching for a receiver on the local network…';
    _statusIsError = false;
    _notify();

    final DiscoveredReceiver? receiver;
    try {
      receiver = await discoverReceiver();
    } on Exception catch (error) {
      _setError(EmisorError.network, cause: error);
      return;
    }
    if (_disposed) {
      return;
    }

    _receiver = receiver;
    _state = receiver != null
        ? EmisorState.connected
        : EmisorState.disconnected;
    if (receiver != null) {
      _statusMessage = 'Connected to ${receiver.label}';
      _statusIsError = false;
    } else {
      const notFound = EmisorError.receiverNotFound;
      _statusMessage = '${notFound.title}. ${notFound.message}';
      _statusIsError = true;
    }
    _notify();
  }

  Future<void> toggleRecording() async {
    final receiver = _receiver;
    if (_isBusy ||
        _recovering ||
        !hasReceiver ||
        receiver == null ||
        _state == EmisorState.reconnecting) {
      return;
    }

    _isBusy = true;
    _notify();

    try {
      if (_state == EmisorState.streaming) {
        await _sender.stop();
        await _foregroundTask.stop();
        if (_disposed) {
          return;
        }
        _resetStreamingClock();
        _resetAudioLevel();
        _alertMessage = null;
        _state = EmisorState.connected;
        _statusMessage = 'Connected to ${receiver.label}';
        _statusIsError = false;
      } else {
        _resetAudioLevel();
        await _sender.start(
          receiverAddress: receiver.address,
          port: receiver.port,
        );
        if (_disposed) {
          return;
        }
        final serviceWarning = await _foregroundTask.start(
          receiverLabel: receiver.label,
        );
        if (_disposed) {
          return;
        }
        _state = EmisorState.streaming;
        _startStreamingClock(reset: true);
        _statusMessage = 'Sending audio to ${receiver.label}';
        _statusIsError = false;
        _alertMessage = serviceWarning;
      }
      _notify();
    } on AudioSenderException catch (error) {
      _setError(emisorErrorForSender(error), cause: error);
    } on Exception catch (error) {
      _setError(EmisorError.unexpected, cause: error);
    } finally {
      if (!_disposed) {
        _isBusy = false;
        _notify();
      }
    }
  }

  Future<void> closeConnection() async {
    if (_isBusy) {
      return;
    }

    _cancelRecovery();
    _isBusy = true;
    _notify();

    try {
      await _sender.stop();
      await _foregroundTask.stop();
    } on Exception catch (error) {
      // Cerrar la conexión no debe dejar la UI bloqueada aunque falle una
      // limpieza interna; el detalle queda solo en el log.
      debugPrint('Could not close the connection cleanly: $error');
    }
    if (_disposed) {
      return;
    }

    _isBusy = false;
    _resetStreamingClock();
    _resetAudioLevel();
    _state = EmisorState.disconnected;
    _receiver = null;
    _errorTitle = null;
    _statusMessage = null;
    _statusIsError = false;
    _alertMessage = null;
    _notify();
  }

  void _onSenderError(AudioSenderException error) {
    // Los fallos de limpieza al detener la captura no deben pisar el estado
    // que el usuario ya provocó (por ejemplo, al pulsar Stop).
    if (_state != EmisorState.streaming) {
      debugPrint('Ignoring audio error outside streaming: $error');
      return;
    }
    _setError(emisorErrorForSender(error), cause: error);
  }

  void _onLinkMetrics(AudioLinkMetrics metrics) {
    if (_disposed) {
      return;
    }
    _linkMetrics = metrics;
    _notify();
  }

  void _onAudioLevel(double level) {
    if (_disposed) {
      return;
    }
    _audioLevel.value = level;
  }

  void _onConnectionLost() {
    if (_disposed || _recovering || _state != EmisorState.streaming) {
      return;
    }
    unawaited(_recoverConnection());
  }

  /// El receptor dejó de responder: detiene el envío y reintenta el
  /// descubrimiento periódicamente hasta recuperar la conexión. Cada intento
  /// usa una generación distinta para poder cancelarse desde la UI.
  Future<void> _recoverConnection() async {
    _recovering = true;
    final generation = ++_recoveryGeneration;
    _pauseStreamingClock();
    _state = EmisorState.reconnecting;
    _statusMessage = 'Connection lost. Searching for the receiver…';
    _statusIsError = false;
    _notify();

    await _sender.stop();
    if (!_isRecoveryActive(generation)) {
      return;
    }
    _resetAudioLevel();
    await _foregroundTask.showReconnecting();
    if (!_isRecoveryActive(generation)) {
      return;
    }

    var delay = const Duration(seconds: 1);
    while (_isRecoveryActive(generation)) {
      DiscoveredReceiver? receiver;
      try {
        receiver = await discoverReceiver();
      } on Exception catch (error) {
        // Un fallo inesperado del sondeo no debe cortar el bucle: se sigue
        // reintentando hasta que el usuario cancele o aparezca el receptor.
        debugPrint('Receiver discovery failed while reconnecting: $error');
      }
      if (!_isRecoveryActive(generation)) {
        return;
      }

      if (receiver != null) {
        try {
          await _sender.start(
            receiverAddress: receiver.address,
            port: receiver.port,
          );
        } on AudioSenderException catch (error) {
          _setError(emisorErrorForSender(error), cause: error);
          return;
        } on Exception catch (error) {
          _setError(EmisorError.unexpected, cause: error);
          return;
        }

        if (!_isRecoveryActive(generation)) {
          await _sender.stop();
          return;
        }

        _receiver = receiver;
        _recovering = false;
        _state = EmisorState.streaming;
        _startStreamingClock();
        _statusMessage = 'Sending audio to ${receiver.label}';
        _statusIsError = false;
        _notify();
        await _foregroundTask.update(receiverLabel: receiver.label);
        return;
      }

      await Future<void>.delayed(delay);
      if (!_isRecoveryActive(generation)) {
        return;
      }
      // Espera creciente para no saturar la red hasta un máximo de 5 s.
      if (delay < const Duration(seconds: 5)) {
        delay = Duration(seconds: delay.inSeconds + 1);
      }
    }
  }

  bool _isRecoveryActive(int generation) =>
      !_disposed && generation == _recoveryGeneration;

  void _cancelRecovery() {
    _recovering = false;
    _recoveryGeneration++;
  }

  /// Arranca o reanuda el cronómetro de streaming y refresca la UI cada
  /// segundo mientras corre.
  void _startStreamingClock({bool reset = false}) {
    if (reset) {
      _streamingStopwatch.reset();
    }
    _streamingStopwatch.start();
    _streamingTicker ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => _notify(),
    );
  }

  void _pauseStreamingClock() {
    _streamingStopwatch.stop();
    _streamingTicker?.cancel();
    _streamingTicker = null;
  }

  void _resetStreamingClock() {
    _pauseStreamingClock();
    _streamingStopwatch.reset();
  }

  void _resetAudioLevel() {
    _audioLevel.value = 0;
  }

  void _setError(EmisorError error, {Object? cause}) {
    if (_disposed) {
      return;
    }

    // El detalle técnico solo se registra; nunca se muestra al usuario.
    if (cause != null) {
      debugPrint('Emisor error: $cause');
    }

    _cancelRecovery();
    _resetStreamingClock();
    _resetAudioLevel();
    _state = EmisorState.error;
    _receiver = null;
    _errorTitle = error.title;
    _statusMessage = error.message;
    _statusIsError = true;
    _alertMessage = null;
    _notify();
    unawaited(_sender.stop());
    unawaited(_foregroundTask.stop());
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRecovery();
    _resetStreamingClock();
    _errorsSubscription?.cancel();
    _connectionLostSubscription?.cancel();
    _linkMetricsSubscription?.cancel();
    _audioLevelSubscription?.cancel();
    _stopRequestsSubscription?.cancel();
    _audioLevel.dispose();
    _sender.dispose();
    unawaited(_foregroundTask.dispose());
    super.dispose();
  }
}
