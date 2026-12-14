import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Medidor de nivel con forma de onda a todo el ancho del panel.
///
/// Pinta el historial de niveles del micrófono como barras verticales
/// simétricas alrededor del centro, de la muestra más antigua a la más
/// reciente. Sin señal dibuja solo la línea de puntos del silencio, quieta.
class LevelWaveform extends StatelessWidget {
  const LevelWaveform({
    super.key,
    required this.color,
    required this.levels,
    this.isActive = false,
  });

  /// Color de las barras.
  final Color color;

  /// Historial de niveles (0..1) en orden cronológico.
  ///
  /// El pintor escucha este [ValueListenable] directamente, así cada cambio de
  /// nivel repinta solo el visual y no reconstruye la pantalla completa.
  final ValueListenable<List<double>> levels;

  /// Solo mientras se transmite el historial mueve las barras; en pausa queda
  /// la línea de puntos del silencio.
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 150,
      child: CustomPaint(
        painter: _WaveformPainter(
          color: color,
          levels: levels,
          isActive: isActive,
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.color,
    required this.levels,
    required this.isActive,
  }) : super(repaint: levels);

  final Color color;
  final ValueListenable<List<double>> levels;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final samples = levels.value;
    if (samples.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    final count = samples.length;
    final centerY = size.height / 2;
    final slot = size.width / count;
    final barWidth = (slot * 0.44).clamp(1.5, 4.0).toDouble();
    final maxHalfHeight = size.height * 0.44;
    final minHalfHeight = barWidth / 2;
    final radius = Radius.circular(barWidth);

    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < count; i++) {
      final level = isActive ? samples[i].clamp(0.0, 1.0) : 0.0;
      final halfHeight =
          minHalfHeight + level * (maxHalfHeight - minHalfHeight);
      final dx = slot * (i + 0.5);

      paint.color = color.withValues(
        alpha: isActive ? 0.55 + 0.35 * level : 0.45,
      );
      final rect = Rect.fromCenter(
        center: Offset(dx, centerY),
        width: barWidth,
        height: halfHeight * 2,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), paint);
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.isActive != isActive ||
      oldDelegate.levels != levels;
}
