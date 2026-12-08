import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/udp_audio_sender.dart';
import 'emisor_state.dart';

/// Lógica de conexión y grabación del emisor.
///
/// Mantiene el estado que consume la pantalla y expone las acciones que el
/// usuario puede disparar. La UI se limita a observar los cambios y componer
/// los widgets con esos datos.
class EmisorController extends ChangeNotifier {
  EmisorController({AudioUdpSender? sender})
    : _sender = sender ?? AudioUdpSender() {
    _errorsSubscription = _sender.errors.listen(_onSenderError);
  }

  final AudioUdpSender _sender;
  final StreamController<String> _messages =
      StreamController<String>.broadcast();
  StreamSubscription<Object>? _errorsSubscription;

  EmisorState _state = EmisorState.disconnected;
  DiscoveredReceiver? _receiver;
  bool _isBusy = false;
  String? _statusMessage;
  bool _disposed = false;

  EmisorState get state => _state;
  bool get isBusy => _isBusy;
  String? get statusMessage => _statusMessage;

  /// Mensajes puntuales que la pantalla muestra como aviso (snackbar).
  Stream<String> get messages => _messages.stream;

  bool get hasReceiver =>
      _state == EmisorState.connected || _state == EmisorState.streaming;

  Future<void> connect() async {
    if (_state == EmisorState.searching) {
      return;
    }

    _state = EmisorState.searching;
    _statusMessage = 'Searching for a receiver on the local network…';
    _notify();

    final receiver = await discoverReceiver();
    if (_disposed) {
      return;
    }

    _receiver = receiver;
    _state = receiver != null
        ? EmisorState.connected
        : EmisorState.disconnected;
    _statusMessage = receiver != null
        ? 'Connected to ${receiver.label}'
        : 'The receiver did not respond. Check that it is running and on '
              'the same network.';
    _notify();
  }

  Future<void> toggleRecording() async {
    final receiver = _receiver;
    if (_isBusy || !hasReceiver || receiver == null) {
      return;
    }

    _isBusy = true;
    _notify();

    try {
      if (_state == EmisorState.streaming) {
        await _sender.stop();
        if (_disposed) {
          return;
        }
        _state = EmisorState.connected;
        _statusMessage = 'Connected to ${receiver.label}';
      } else {
        await _sender.start(
          receiverAddress: receiver.address,
          port: receiver.port,
        );
        if (_disposed) {
          return;
        }
        _state = EmisorState.streaming;
        _statusMessage = 'Sending audio to ${receiver.label}';
      }
      _notify();
    } on AudioSenderException catch (error) {
      _setError(error.message);
    } on Exception catch (error) {
      _setError('Could not use the microphone: $error');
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

    _isBusy = true;
    _notify();

    await _sender.stop();
    if (_disposed) {
      return;
    }

    _isBusy = false;
    _state = EmisorState.disconnected;
    _receiver = null;
    _statusMessage = 'Connection closed';
    _notify();
  }

  void _onSenderError(Object error) {
    _setError('Audio error: $error');
  }

  void _setError(String message) {
    if (_disposed) {
      return;
    }

    _state = EmisorState.error;
    _receiver = null;
    _statusMessage = message;
    _notify();
    _messages.add(message);
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _errorsSubscription?.cancel();
    _messages.close();
    _sender.dispose();
    super.dispose();
  }
}
