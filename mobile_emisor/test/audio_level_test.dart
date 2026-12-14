import 'dart:typed_data';

import 'package:app_movil/audio/audio_level.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _pcm16(List<int> samples) {
  final data = ByteData(samples.length * 2);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(i * 2, samples[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

void main() {
  group('pcm16Rms', () {
    test('el silencio da RMS cero', () {
      expect(pcm16Rms(_pcm16(const [0, 0, 0, 0])), 0);
    });

    test('un bloque vacío o de un byte da cero', () {
      expect(pcm16Rms(Uint8List(0)), 0);
      expect(pcm16Rms(Uint8List.fromList(const [0x7f])), 0);
    });

    test('una señal a media escala da RMS 0.5', () {
      expect(pcm16Rms(_pcm16(const [16384, -16384])), closeTo(0.5, 0.001));
    });
  });

  group('pcm16Level', () {
    test('el silencio queda en 0', () {
      expect(pcm16Level(_pcm16(const [0, 0])), 0);
    });

    test('una señal a plena escala queda cerca de 1', () {
      expect(pcm16Level(_pcm16(const [32767, -32768])), closeTo(1, 0.001));
    });

    test('mapea el RMS en dBFS a la escala visible', () {
      // Media escala son -6 dBFS, es decir, ~90 % del rango de 60 dB.
      expect(pcm16Level(_pcm16(const [16384])), closeTo(0.9, 0.01));
      // ~1 % de escala son -40 dBFS, un tercio del rango.
      expect(pcm16Level(_pcm16(const [328])), closeTo(0.33, 0.01));
    });
  });

  group('AudioLevelMeter', () {
    test('sube rápido y baja lento según attack y release', () {
      final meter = AudioLevelMeter(attack: 1, release: 0.5);

      final loud = meter.addPcm16(_pcm16(const [32767, -32768]));
      expect(loud, closeTo(1, 0.001));

      final falling = meter.addPcm16(_pcm16(const [0, 0]));
      expect(falling, closeTo(0.5, 0.001));

      final fallingMore = meter.addPcm16(_pcm16(const [0, 0]));
      expect(fallingMore, closeTo(0.25, 0.001));
    });

    test('reset vuelve al silencio', () {
      final meter = AudioLevelMeter()
        ..addPcm16(_pcm16(const [32767, -32768]))
        ..reset();

      expect(meter.level, 0);
    });
  });

  group('AudioLevelHistory', () {
    test('empieza en silencio con el tamaño de la ventana', () {
      final history = AudioLevelHistory(capacity: 4);

      expect(history.snapshot(), const [0, 0, 0, 0]);
    });

    test('devuelve las muestras de la más antigua a la más reciente', () {
      final history = AudioLevelHistory(capacity: 4)
        ..add(0.1)
        ..add(0.2);

      expect(history.snapshot(), [0, 0, 0.1, 0.2]);
    });

    test('al llenarse descarta las muestras más antiguas', () {
      final history = AudioLevelHistory(capacity: 3)
        ..add(0.1)
        ..add(0.2)
        ..add(0.3)
        ..add(0.4);

      expect(history.snapshot(), [0.2, 0.3, 0.4]);
    });

    test('recorta los niveles fuera del rango 0..1', () {
      final history = AudioLevelHistory(capacity: 2)
        ..add(-1)
        ..add(2);

      expect(history.snapshot(), [0, 1]);
    });

    test('clear vuelve al silencio', () {
      final history = AudioLevelHistory(capacity: 3)
        ..add(0.7)
        ..clear();

      expect(history.snapshot(), const [0, 0, 0]);
    });
  });
}
