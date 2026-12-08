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

/// Receptor descubierto en la red local.
class DiscoveredReceiver {
  const DiscoveredReceiver({required this.address, required this.port});

  final InternetAddress address;
  final int port;

  String get label => '${address.address}:$port';
}

const String _broadcastAddress = '255.255.255.255';

Future<DiscoveredReceiver?> discoverReceiver({
  int port = AudioProtocol.receiverPort,
  Duration timeout = const Duration(seconds: 2),
}) async {
  if (!_isValidPort(port)) {
    return null;
  }

  RawDatagramSocket? socket;
  StreamSubscription<RawSocketEvent>? subscription;

  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    final activeSocket = socket;
    activeSocket.broadcastEnabled = true;

    final response = Completer<DiscoveredReceiver?>();
    subscription = activeSocket.listen((event) {
      if (event != RawSocketEvent.read) {
        return;
      }
      final datagram = activeSocket.receive();
      if (datagram != null && _isPong(datagram.data)) {
        if (!response.isCompleted) {
          response.complete(
            DiscoveredReceiver(address: datagram.address, port: datagram.port),
          );
        }
      }
    });

    final broadcast = InternetAddress(_broadcastAddress);
    // Se repite el sondeo por si se pierde algún datagrama UDP.
    for (var attempt = 0; attempt < 3; attempt++) {
      activeSocket.send(AudioProtocol.pingPacket, broadcast, port);
    }

    return await response.future.timeout(timeout, onTimeout: () => null);
  } on SocketException {
    return null;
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
  Future<void> start({
    required InternetAddress receiverAddress,
    required int port,
  }) async {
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

    final socket = await RawDatagramSocket.bind(
      _bindAddressFor(receiverAddress),
      0,
    );

    try {
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: AudioProtocol.sampleRate,
          numChannels: AudioProtocol.channels,
        ),
      );

      _socket = socket;
      _receiverAddress = receiverAddress;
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
