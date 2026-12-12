import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';

/// Píldora oscura con un punto de color y una etiqueta de estado.
///
/// La usan el panel de descubrimiento y el panel de streaming para mostrar
/// estados como *Not connected*, *Searching*, *Standby* o *Streaming*.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.animate = false,
  });

  final String label;

  /// Color del punto indicador.
  final Color color;

  /// Hace latir el punto mientras el estado está en curso.
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dot = Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: EmisorColors.surfaceRaised,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: EmisorColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (animate)
            dot
                .animate(
                  onPlay: (controller) => controller.repeat(reverse: true),
                )
                .scale(
                  begin: const Offset(0.75, 0.75),
                  end: const Offset(1.2, 1.2),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeInOut,
                )
          else
            dot,
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: Text(
              label,
              key: ValueKey('status-pill-$label'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: EmisorColors.textSecondary,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
