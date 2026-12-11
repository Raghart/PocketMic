import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';

/// Radar animado del panel de descubrimiento de receptores.
class ReceiverRadar extends StatefulWidget {
  const ReceiverRadar({
    super.key,
    required this.color,
    this.icon = Icons.wifi,
    this.highlighted = false,
  });

  /// Color del barrido, los anillos y el icono central.
  final Color color;

  /// Icono del núcleo.
  final IconData icon;

  /// Intensifica la animación con ondas expansivas (por ejemplo, al buscar).
  final bool highlighted;

  @override
  State<ReceiverRadar> createState() => _ReceiverRadarState();
}

class _ReceiverRadarState extends State<ReceiverRadar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  bool _running = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _sweep.stop();
      _sweep.value = 0;
      _running = false;
    } else if (!_running) {
      _sweep.repeat();
      _running = true;
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RadarPainter(
                progress: _sweep,
                color: widget.color,
                highlighted: widget.highlighted,
              ),
            ),
          ),
          FractionallySizedBox(
            widthFactor: 0.36,
            heightFactor: 0.36,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    widget.color.withValues(alpha: 0.34),
                    widget.color.withValues(alpha: 0.12),
                  ],
                ),
                border: Border.all(color: widget.color.withValues(alpha: 0.45)),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.22),
                    blurRadius: 28,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Icon(
                      widget.icon,
                      color: widget.color,
                      shadows: [
                        Shadow(
                          color: widget.color.withValues(alpha: 0.7),
                          blurRadius: 16,
                        ),
                      ],
                    ),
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
  _RadarPainter({
    required this.progress,
    required this.color,
    required this.highlighted,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final bool highlighted;

  static const _ringFactors = [0.30, 0.50, 0.70, 0.90];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final angle = progress.value * math.pi * 2;

    _paintGlow(canvas, center, radius);
    _paintGrid(canvas, center, radius);
    _paintRings(canvas, center, radius);
    _paintSweep(canvas, center, radius, angle);
    _paintPulses(canvas, center, radius, progress.value);
  }

  void _paintGlow(Canvas canvas, Offset center, double radius) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.10),
          color.withValues(alpha: 0.02),
          color.withValues(alpha: 0),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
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

  void _paintSweep(Canvas canvas, Offset center, double radius, double angle) {
    final sweepRadius = radius * 0.90;
    const trail = math.pi * 0.55;
    final wedge = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(
        Rect.fromCircle(center: center, radius: sweepRadius),
        angle - trail,
        trail,
        false,
      )
      ..close();

    final shader = SweepGradient(
      startAngle: angle - trail,
      endAngle: angle,
      colors: [
        color.withValues(alpha: 0),
        color.withValues(alpha: 0.07),
        color.withValues(alpha: 0.20),
      ],
      stops: const [0, 0.65, 1],
    ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawPath(wedge, Paint()..shader = shader);

    final tip = center + Offset(math.cos(angle), math.sin(angle)) * sweepRadius;
    canvas
      ..drawLine(
        center,
        tip,
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..strokeWidth = 1.2,
      )
      ..drawCircle(
        tip,
        4,
        Paint()
          ..color = color.withValues(alpha: 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawCircle(tip, 2, Paint()..color = color);
  }

  void _paintPulses(
    Canvas canvas,
    Offset center,
    double radius,
    double progress,
  ) {
    if (highlighted) {
      for (var i = 0; i < 2; i++) {
        final phase = (progress + i * 0.5) % 1.0;
        final pulseRadius = radius * (0.30 + 0.62 * phase);
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = color.withValues(alpha: (1 - phase) * 0.35);
        canvas.drawCircle(center, pulseRadius, paint);
      }
      return;
    }

    final breath = (math.sin(progress * math.pi * 2) + 1) / 2;
    canvas.drawCircle(
      center,
      radius * (0.30 + 0.03 * breath),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.08 + 0.05 * breath),
    );
  }

  @override
  bool shouldRepaint(_RadarPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.highlighted != highlighted;
}
