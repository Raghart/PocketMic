import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Visual central del panel de streaming: un micrófono rodeado de anillos y
/// barras de nivel que crecen y se encogen con el volumen capturado.
class VoiceInputVisual extends StatelessWidget {
  const VoiceInputVisual({
    super.key,
    required this.color,
    required this.level,
    this.isActive = false,
  });

  /// Color del micrófono, los anillos y las barras.
  final Color color;

  /// Nivel de volumen (0..1) del audio capturado por el micrófono.
  ///
  /// El pintor escucha este [ValueListenable] directamente, así cada cambio de
  /// nivel repinta solo el visual y no reconstruye la pantalla completa.
  final ValueListenable<double> level;

  /// Solo mientras se transmite el nivel mueve las barras; en pausa quedan al
  /// mínimo y quietas.
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _VoiceInputPainter(
                level: level,
                color: color,
                isActive: isActive,
              ),
            ),
          ),
          _MicCore(color: color),
        ],
      ),
    );
  }
}

/// Núcleo circular con el icono del micrófono.
class _MicCore extends StatelessWidget {
  const _MicCore({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 84,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.30),
              color.withValues(alpha: 0.08),
            ],
          ),
          border: Border.all(color: color.withValues(alpha: 0.55)),
        ),
        child: Center(child: Icon(Icons.mic, size: 34, color: color)),
      ),
    );
  }
}

class _VoiceInputPainter extends CustomPainter {
  _VoiceInputPainter({
    required this.level,
    required this.color,
    required this.isActive,
  }) : super(repaint: level);

  final ValueListenable<double> level;
  final Color color;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.height * 0.24;
    final amplitude = isActive ? level.value.clamp(0.0, 1.0) : 0.0;

    _paintRings(canvas, center, radius);
    _paintLevelBars(canvas, center, radius, amplitude);
    _paintTopDot(canvas, center, radius);
  }

  void _paintRings(Canvas canvas, Offset center, double radius) {
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: 0.18);
    canvas.drawCircle(center, radius * 1.28, inner);

    final dashed = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: 0.34);
    _paintDashedCircle(canvas, center, radius * 1.5, dashed);

    final dots = Paint()..color = color.withValues(alpha: 0.16);
    for (var i = 0; i < 32; i++) {
      final angle = math.pi * 2 / 32 * i;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius * 1.78);
      canvas.drawCircle(point, 1.2, dots);
    }
  }

  void _paintDashedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    const dashes = 56;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final dashAngle = math.pi * 2 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, dashAngle * i, dashAngle * 0.45, false, paint);
    }
  }

  /// Barras simétricas a ambos lados del micrófono. La altura de cada barra
  /// depende del nivel de volumen: quietas al mínimo sin señal y más altas a
  /// medida que sube el nivel.
  void _paintLevelBars(
    Canvas canvas,
    Offset center,
    double radius,
    double amplitude,
  ) {
    const count = 7;
    const barWidth = 4.0;
    const baseHeights = [34.0, 28.0, 22.0, 16.0, 12.0, 9.0, 7.0];

    final bankStart = radius * 1.6;
    final available = center.dx - bankStart - 10;
    if (available < count * barWidth) {
      return;
    }
    final gap = ((available - count * barWidth) / (count - 1)).clamp(2.0, 6.0);
    final growth = 0.22 + 1.07 * amplitude;

    for (final direction in const [-1.0, 1.0]) {
      for (var i = 0; i < count; i++) {
        final dx =
            center.dx +
            direction * (bankStart + i * (barWidth + gap) + barWidth / 2);
        final barHeight = (baseHeights[i] * growth).clamp(4.0, 44.0).toDouble();
        final alpha =
            (isActive
                    ? (0.72 - i * 0.07).clamp(0.22, 0.72)
                    : (0.40 - i * 0.05).clamp(0.12, 0.40))
                .toDouble();
        final paint = Paint()
          ..color = color.withValues(alpha: alpha)
          ..style = PaintingStyle.fill;
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(dx, center.dy),
            width: barWidth,
            height: barHeight,
          ),
          const Radius.circular(999),
        );
        canvas.drawRRect(rect, paint);
      }
    }
  }

  void _paintTopDot(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center.translate(0, -radius * 1.95),
      2,
      Paint()..color = color.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(_VoiceInputPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.isActive != isActive ||
      oldDelegate.level != level;
}
