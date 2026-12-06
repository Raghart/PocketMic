import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:record/record.dart';

import 'audio_protocol.dart';
import 'pcm_packetizer.dart';

/// Error de la lógica de emisión (permiso, configuración o socket).
class AudioSenderException implements Exception {
  const AudioSenderException(this.message);

  final String message;

  @override
  String toString() => 'AudioSenderException: $message';
}

/// Comprueba si el receptor responde al sondeo UDP en [ip]:[port].
///
/// UDP no tiene conexión, así que se envía un paquete [AudioProtocol.pingPacket]
/// y se espera un [AudioProtocol.pongPacket] durante [timeout]. El receptor
/// debe implementar esa respuesta; si no contesta, se considera inalcanzable.
Future<bool> checkUdpReachability(
  String ip,
  int port, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  if (!_isValidPort(port)) {
    return false;
  }

  RawDatagramSocket? socket;
  StreamSubscription<RawSocketEvent>? subscription;

  try {
    final address = await _resolveAddress(ip);
    socket = await RawDatagramSocket.bind(_bindAddressFor(address), 0);
    final activeSocket = socket;

    final response = Completer<bool>();
    subscription = activeSocket.listen((event) {
      if (event != RawSocketEvent.read) {
        return;
      }
      final datagram = activeSocket.receive();
      if (datagram != null && _isPong(datagram.data)) {
        if (!response.isCompleted) {
          response.complete(true);
        }
      }
    });

    // Se repite el sondeo por si se pierde algún datagrama UDP.
    for (var attempt = 0; attempt < 3; attempt++) {
      activeSocket.send(AudioProtocol.pingPacket, address, port);
    }

    return await response.future.timeout(timeout, onTimeout: () => false);
  } on SocketException {
    return false;
  } on AudioSenderException {
    return false;
  } finally {
    await subscription?.cancel();
    socket?.close();
  }
}

/// Captura el micrófono y transmite el audio por UDP al receptor.
/// Los errores que ocurren después de [start] (por ejemplo, si el micrófono
/// deja de entregar datos o falla el socket) se publican en [errors].
class AudioUdpSender {
  final AudioRecorder _recorder = AudioRecorder();
  final StreamController<Object> _errors = StreamController<Object>.broadcast();

  RawDatagramSocket? _socket;
  InternetAddress? _receiverAddress;
  int? _receiverPort;
  PcmPacketizer? _packetizer;
  StreamSubscription<Uint8List>? _audioSubscription;
  bool _isStreaming = false;
  bool _disposed = false;

  bool get isStreaming => _isStreaming;

  /// Errores asíncronos de captura o de envío.
  Stream<Object> get errors => _errors.stream;

  /// Pide permiso, abre el socket UDP y empieza a enviar audio del micrófono.
  Future<void> start({required String ip, required int port}) async {
    if (_disposed) {
      throw const AudioSenderException('El emisor ya fue liberado.');
    }
    if (_isStreaming) {
      throw const AudioSenderException('Ya hay una transmisión activa.');
    }
    if (!_isValidPort(port)) {
      throw const AudioSenderException('El puerto debe estar entre 1 y 65535.');
    }

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      throw const AudioSenderException(
        'No hay permiso para usar el micrófono.',
      );
    }

    final address = await _resolveAddress(ip);
    final socket = await RawDatagramSocket.bind(_bindAddressFor(address), 0);

    try {
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: AudioProtocol.sampleRate,
          numChannels: AudioProtocol.channels,
        ),
      );

      _socket = socket;
      _receiverAddress = address;
      _receiverPort = port;
      _packetizer = PcmPacketizer(AudioProtocol.bytesPerPacket);
      _isStreaming = true;
      _audioSubscription = stream.listen(
        _sendAudio,
        onError: (Object error, StackTrace stackTrace) {
          _errors.add(error);
          unawaited(stop());
        },
        cancelOnError: true,
      );
    } catch (_) {
      socket.close();
      rethrow;
    }
  }

  /// Detiene la captura, cierra el socket y descarta el audio incompleto.
  Future<void> stop() async {
    if (!_isStreaming) {
      return;
    }
    _isStreaming = false;

    final subscription = _audioSubscription;
    _audioSubscription = null;
    await subscription?.cancel();

    try {
      await _recorder.stop();
    } on Exception catch (error) {
      _errors.add(error);
    } finally {
      _socket?.close();
      _socket = null;
      _receiverAddress = null;
      _receiverPort = null;
      _packetizer?.reset();
      _packetizer = null;
    }
  }

  /// Detiene la transmisión y libera el grabador.
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    await stop();
    await _recorder.dispose();
    await _errors.close();
  }

  void _sendAudio(Uint8List chunk) {
    final socket = _socket;
    final address = _receiverAddress;
    final port = _receiverPort;
    final packetizer = _packetizer;
    if (socket == null ||
        address == null ||
        port == null ||
        packetizer == null) {
      return;
    }

    for (final packet in packetizer.add(chunk)) {
      try {
        socket.send(packet, address, port);
      } on SocketException catch (error) {
        _errors.add(error);
        unawaited(stop());
        return;
      }
    }
  }
}

Future<InternetAddress> _resolveAddress(String host) async {
  final addresses = await InternetAddress.lookup(host);
  if (addresses.isEmpty) {
    throw AudioSenderException('No se pudo resolver la IP "$host".');
  }
  return addresses.first;
}

InternetAddress _bindAddressFor(InternetAddress address) {
  return address.type == InternetAddressType.IPv6
      ? InternetAddress.anyIPv6
      : InternetAddress.anyIPv4;
}

bool _isValidPort(int port) => port >= 1 && port <= 65535;

bool _isPong(Uint8List data) {
  const expected = AudioProtocol.pongPacket;
  if (data.length != expected.length) {
    return false;
  }
  for (var i = 0; i < expected.length; i++) {
    if (data[i] != expected[i]) {
      return false;
    }
  }
  return true;
}
