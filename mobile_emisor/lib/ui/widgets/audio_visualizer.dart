import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Visualizador en vivo del nivel del micrófono.
class AudioVisualizer extends StatefulWidget {
  const AudioVisualizer({
    super.key,
    required this.color,
    required this.level,
    this.isActive = false,
  });

  /// Color de las barras.
  final Color color;

  /// Nivel actual (0..1).
  ///
  /// El pintor escucha este [ValueListenable] directamente, así cada cambio de
  /// nivel repinta solo el visual y no reconstruye la pantalla completa.
  final ValueListenable<double> level;

  /// Solo mientras se transmite el visual responde al nivel; en pausa queda en
  /// reposo.
  final bool isActive;

  @override
  State<AudioVisualizer> createState() => _AudioVisualizerState();
}

class _AudioVisualizerState extends State<AudioVisualizer>
    with SingleTickerProviderStateMixin {
  /// Por debajo de este nivel se considera silencio y la onda se detiene.
  static const double _silenceThreshold = 0.02;

  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    widget.level.addListener(_syncWave);
    _syncWave();
  }

  @override
  void didUpdateWidget(AudioVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level) {
      oldWidget.level.removeListener(_syncWave);
      widget.level.addListener(_syncWave);
    }
    if (oldWidget.isActive != widget.isActive) {
      _syncWave();
    }
  }

  @override
  void dispose() {
    widget.level.removeListener(_syncWave);
    _wave.dispose();
    super.dispose();
  }

  /// La onda solo corre mientras hay sonido; en reposo se detiene para no
  /// gastar CPU durante toda la transmisión.
  void _syncWave() {
    final shouldAnimate =
        widget.isActive && widget.level.value > _silenceThreshold;
    if (shouldAnimate && !_wave.isAnimating) {
      _wave.repeat();
    } else if (!shouldAnimate && _wave.isAnimating) {
      _wave.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 150,
      child: CustomPaint(
        painter: _AudioVisualizerPainter(
          color: widget.color,
          level: widget.level,
          wave: _wave,
          isActive: widget.isActive,
        ),
      ),
    );
  }
}

class _AudioVisualizerPainter extends CustomPainter {
  _AudioVisualizerPainter({
    required this.color,
    required this.level,
    required this.wave,
    required this.isActive,
  }) : super(repaint: Listenable.merge([level, wave]));

  static const double _barSpacing = 6;
  static const double _barWidth = 2.6;

  final Color color;
  final ValueListenable<double> level;
  final Animation<double> wave;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }

    final amplitude = isActive ? level.value.clamp(0.0, 1.0) : 0.0;
    final count = math.max(1, (size.width / _barSpacing).round() + 1);
    final step = count > 1 ? (size.width - _barWidth) / (count - 1) : 0.0;
    final centerY = size.height / 2;
    final maxHalf = size.height * 0.46;
    final minHalf = _barWidth / 2;
    final phase = wave.value * math.pi * 2;
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < count; i++) {
      final position = count > 1 ? i / (count - 1) : 0.5;
      // Envolvente de lente: máximo en el centro y fino en los bordes.
      final envelope = math.pow(math.sin(math.pi * position), 0.8).toDouble();
      // Dos ondas desfasadas para que el movimiento no sea un patrón plano.
      final travel = 0.5 + 0.5 * math.sin(phase + position * math.pi * 5.5);
      final flutter =
          0.5 + 0.5 * math.sin(phase * 1.7 - position * math.pi * 2.5);
      final motion = 0.3 + 0.7 * (travel * 0.65 + flutter * 0.35);
      final half = minHalf + maxHalf * amplitude * envelope * motion;
      final dx = _barWidth / 2 + step * i;

      paint.color = color.withValues(
        alpha: isActive ? 0.55 + 0.4 * amplitude : 0.5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(dx, centerY),
            width: _barWidth,
            height: half * 2,
          ),
          const Radius.circular(_barWidth),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_AudioVisualizerPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.isActive != isActive ||
      oldDelegate.level != level ||
      oldDelegate.wave != wave;
}
