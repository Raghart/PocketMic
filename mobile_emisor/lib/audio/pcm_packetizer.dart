import 'dart:typed_data';

/// Reagrupa los trozos PCM que entrega el micrófono en paquetes de tamaño fijo.
///
/// `record` no garantiza el tamaño de cada trozo del stream, pero el receptor
/// espera datagramas con exactamente [packetSize] bytes. Los bytes que no
/// completan un paquete se guardan para el siguiente trozo.
class PcmPacketizer {
  PcmPacketizer(this.packetSize) : assert(packetSize > 0);

  final int packetSize;

  Uint8List _pending = Uint8List(0);

  /// Bytes pendientes de completar un paquete. Útil para pruebas y diagnóstico.
  Uint8List get pending => _pending;

  /// Añade [bytes] y devuelve los paquetes completos que se pueden enviar.
  List<Uint8List> add(Uint8List bytes) {
    if (bytes.isEmpty) {
      return const [];
    }

    final Uint8List data;
    if (_pending.isEmpty) {
      data = bytes;
    } else {
      data = Uint8List(_pending.length + bytes.length)
        ..setRange(0, _pending.length, _pending)
        ..setRange(_pending.length, _pending.length + bytes.length, bytes);
    }

    final packets = <Uint8List>[];
    var offset = 0;
    while (data.length - offset >= packetSize) {
      packets.add(Uint8List.sublistView(data, offset, offset + packetSize));
      offset += packetSize;
    }

    _pending = offset == data.length
        ? Uint8List(0)
        : Uint8List.sublistView(data, offset);

    return packets;
  }

  /// Descarta los bytes incompletos (por ejemplo, al detener la captura).
  void reset() {
    _pending = Uint8List(0);
  }
}
