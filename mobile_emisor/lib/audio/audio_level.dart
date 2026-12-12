import 'dart:math' as math;
import 'dart:typed_data';

/// Nivel de volumen percibido (0..1) a partir de bloques PCM 16 bits.
class AudioLevelMeter {
  AudioLevelMeter({this.attack = 0.55, this.release = 0.18, this.floorDb = 60})
    : assert(attack > 0 && attack <= 1),
      assert(release >= 0 && release < 1),
      assert(floorDb > 0);

  /// Fracción del salto que se aplica al subir el nivel (0..1).
  final double attack;

  /// Fracción del salto que se aplica al bajar el nivel (0..1).
  final double release;

  /// Rango dinámico, en dB, que se mapea a la escala visible.
  final double floorDb;

  double _level = 0;

  /// Último nivel suavizado publicado.
  double get level => _level;

  /// Procesa un bloque PCM 16 bits little-endian y devuelve el nivel suavizado.
  double addPcm16(Uint8List bytes) {
    final target = pcm16Level(bytes, floorDb: floorDb);
    final factor = target > _level ? attack : release;
    _level += (target - _level) * factor;
    return _level;
  }

  /// Vuelve al silencio (por ejemplo, al detener la transmisión).
  void reset() {
    _level = 0;
  }
}

/// Nivel 0..1 de un bloque PCM 16 bits little-endian según su RMS en dBFS.
double pcm16Level(Uint8List bytes, {double floorDb = 60}) {
  final rms = pcm16Rms(bytes);
  if (rms <= 0 || floorDb <= 0) {
    return 0;
  }
  final db = 20 * math.log(rms) / math.ln10;
  return ((db + floorDb) / floorDb).clamp(0.0, 1.0);
}

/// RMS normalizado (0..1) de un bloque PCM 16 bits little-endian.
double pcm16Rms(Uint8List bytes) {
  final sampleCount = bytes.length ~/ 2;
  if (sampleCount == 0) {
    return 0;
  }

  final data = ByteData.sublistView(bytes);
  var sumSquares = 0.0;
  for (var i = 0; i < sampleCount; i++) {
    final sample = data.getInt16(i * 2, Endian.little) / 32768.0;
    sumSquares += sample * sample;
  }
  return math.sqrt(sumSquares / sampleCount);
}
