import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';

/// Radar estático del panel de descubrimiento de receptores.
class ReceiverRadar extends StatelessWidget {
  const ReceiverRadar({super.key, required this.color, this.icon = Icons.wifi});

  /// Color de los anillos y del icono central.
  final Color color;

  /// Icono del núcleo.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _RadarPainter(color: color)),
          ),
          FractionallySizedBox(
            widthFactor: 0.36,
            heightFactor: 0.36,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    color.withValues(alpha: 0.34),
                    color.withValues(alpha: 0.12),
                  ],
                ),
                border: Border.all(color: color.withValues(alpha: 0.45)),
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Icon(icon, color: color),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({required this.color});

  final Color color;

  static const _ringFactors = [0.30, 0.50, 0.70, 0.90];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    _paintGrid(canvas, center, radius);
    _paintRings(canvas, center, radius);
  }

  void _paintGrid(Canvas canvas, Offset center, double radius) {
    final plusPaint = Paint()
      ..color = EmisorColors.outline.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final angle = math.pi / 2 * i;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius * 0.98);
      _paintPlus(canvas, point, 3.5, plusPaint);
    }

    final dotPaint = Paint()
      ..color = EmisorColors.outline.withValues(alpha: 0.30);
    for (var i = 0; i < 8; i++) {
      final angle = math.pi / 4 * i + math.pi / 8;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius * 0.88);
      canvas.drawCircle(point, 1.4, dotPaint);
    }
  }

  void _paintPlus(Canvas canvas, Offset center, double length, Paint paint) {
    canvas
      ..drawLine(
        center.translate(-length, 0),
        center.translate(length, 0),
        paint,
      )
      ..drawLine(
        center.translate(0, -length),
        center.translate(0, length),
        paint,
      );
  }

  void _paintRings(Canvas canvas, Offset center, double radius) {
    for (var i = 0; i < _ringFactors.length; i++) {
      final ringRadius = radius * _ringFactors[i];
      final isOuter = i == _ringFactors.length - 1;
      final ringColor = isOuter ? EmisorColors.outline : color;
      final alpha = isOuter ? 0.22 : 0.14 + i * 0.04;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ringColor.withValues(alpha: alpha);
      if (isOuter) {
        _paintDashedCircle(canvas, center, ringRadius, paint);
      } else {
        canvas.drawCircle(center, ringRadius, paint);
      }
    }
  }

  void _paintDashedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    const dashes = 48;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final dashAngle = math.pi * 2 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, dashAngle * i, dashAngle * 0.45, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RadarPainter oldDelegate) => oldDelegate.color != color;
}
