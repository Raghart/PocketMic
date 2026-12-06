import 'dart:typed_data';

import 'package:app_movil/audio/pcm_packetizer.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _bytes(int length, {int start = 0}) {
  return Uint8List.fromList(
    List<int>.generate(length, (index) => (start + index) % 256),
  );
}

void main() {
  group('PcmPacketizer', () {
    test('no emite paquetes hasta completar el tamaño', () {
      final packetizer = PcmPacketizer(1920);

      expect(packetizer.add(_bytes(1000)), isEmpty);
      expect(packetizer.pending.length, 1000);
    });

    test('emite el paquete completo y conserva los bytes sobrantes', () {
      final packetizer = PcmPacketizer(1920);

      packetizer.add(_bytes(1000));
      final packets = packetizer.add(_bytes(1000, start: 1000));

      expect(packets, hasLength(1));
      expect(packets.single.length, 1920);
      expect(packets.single[0], 0);
      expect(packets.single[1919], 1919 % 256);
      expect(packetizer.pending.length, 80);
      expect(packetizer.pending[0], 1920 % 256);
    });

    test('separa varios paquetes de un trozo grande', () {
      final packetizer = PcmPacketizer(1920);

      final packets = packetizer.add(_bytes(5000));

      expect(packets, hasLength(2));
      expect(packets[0].length, 1920);
      expect(packets[1].length, 1920);
      expect(packetizer.pending.length, 5000 - 2 * 1920);
    });

    test('reset descarta los bytes incompletos', () {
      final packetizer = PcmPacketizer(1920)
        ..add(_bytes(500))
        ..reset();

      expect(packetizer.pending, isEmpty);
      expect(packetizer.add(_bytes(100)), isEmpty);
    });
  });
}
