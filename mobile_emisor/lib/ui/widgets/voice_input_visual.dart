import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Visual central del panel de streaming: un micrófono rodeado de anillos y
/// barras de audio que se mueven mientras se transmite.
class VoiceInputVisual extends StatefulWidget {
  const VoiceInputVisual({
    super.key,
    required this.color,
    this.isActive = false,
  });

  /// Color del micrófono, los anillos y la forma de onda.
  final Color color;

  /// Anima las barras mientras la app está enviando audio.
  final bool isActive;

  @override
  State<VoiceInputVisual> createState() => _VoiceInputVisualState();
}

class _VoiceInputVisualState extends State<VoiceInputVisual>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant VoiceInputVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (widget.isActive && !_reduceMotion) {
      if (!_wave.isAnimating) {
        _wave.repeat();
      }
    } else {
      _wave.stop();
      _wave.value = 0;
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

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
                progress: _wave,
                color: widget.color,
                isActive: widget.isActive,
              ),
            ),
          ),
          _MicCore(color: widget.color),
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
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.22),
              blurRadius: 30,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Center(
          child: Icon(
            Icons.mic,
            size: 34,
            color: color,
            shadows: [
              Shadow(
                color: color.withValues(alpha: 0.7),
                blurRadius: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoiceInputPainter extends CustomPainter {
  _VoiceInputPainter({
    required this.progress,
    required this.color,
    required this.isActive,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final height = size.height;
    final radius = height * 0.24;
    final phase = progress.value;

    _paintGlow(canvas, size, center, radius);
    _paintRings(canvas, center, radius);
    _paintPulse(canvas, center, radius, phase);
    _paintWaveform(canvas, size, center, radius, phase);
    _paintTopDot(canvas, center, radius);
  }

  void _paintGlow(Canvas canvas, Size size, Offset center, double radius) {
    final rect = Rect.fromCircle(center: center, radius: radius * 2.4);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.10),
          color.withValues(alpha: 0.02),
          color.withValues(alpha: 0),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(rect);
    canvas.drawOval(rect, paint);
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

  /// Onda expansiva que recorre el anillo exterior mientras hay audio.
  void _paintPulse(
    Canvas canvas,
    Offset center,
    double radius,
    double phase,
  ) {
    if (!isActive) {
      return;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = color.withValues(alpha: (1 - phase) * 0.20);
    canvas.drawCircle(center, radius * (1.5 + 0.55 * phase), paint);
  }

  void _paintWaveform(
    Canvas canvas,
    Size size,
    Offset center,
    double radius,
    double phase,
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

    for (final direction in const [-1.0, 1.0]) {
      for (var i = 0; i < count; i++) {
        final dx = center.dx +
            direction * (bankStart + i * (barWidth + gap) + barWidth / 2);
        final wavePhase = phase * math.pi * 2 + i * 0.75;
        final motion = isActive
            ? 0.6 + 0.4 * ((math.sin(wavePhase) + 1) / 2)
            : 0.6;
        final barHeight = (baseHeights[i] * motion).clamp(4.0, 44.0);
        final alpha = (0.72 - i * 0.07).clamp(0.22, 0.72);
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
      oldDelegate.color != color || oldDelegate.isActive != isActive;
}
