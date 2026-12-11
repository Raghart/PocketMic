import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';
import '../emisor_state.dart';
import 'receiver_radar.dart';

/// Panel central que se muestra mientras no hay un receptor conectado.
class DiscoveryPanel extends StatelessWidget {
  const DiscoveryPanel({
    super.key,
    required this.state,
    required this.message,
    this.errorTitle,
  });

  final EmisorState state;
  final String? message;

  /// Título específico del último error, ya libre de detalles técnicos.
  final String? errorTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searching = state == EmisorState.searching;
    final (badge, badgeColor, title, icon, radarColor) = switch (state) {
      EmisorState.searching => (
        'Searching',
        EmisorColors.accent,
        'Looking for a receiver',
        Icons.wifi,
        EmisorColors.accent,
      ),
      EmisorState.error => (
        'Not connected',
        EmisorColors.error,
        errorTitle ?? 'Something went wrong',
        Icons.wifi_off,
        EmisorColors.error,
      ),
      _ => (
        'Not connected',
        EmisorColors.outline,
        'Find a receiver',
        Icons.wifi,
        EmisorColors.accent,
      ),
    };
    final subtitle = message ?? 'Connect to a computer before streaming.';

    return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'LOCAL NETWORK',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: EmisorColors.outline,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _StatusPill(
                      label: badge,
                      color: badgeColor,
                      animate: searching,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 192,
                  child: Center(
                    child: SizedBox(
                      width: 192,
                      child: ReceiverRadar(
                        color: radarColor,
                        icon: icon,
                        highlighted: searching,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: Text(
                    title,
                    key: ValueKey('title-$title'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: EmisorColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 22,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: Text(
                    subtitle,
                    key: ValueKey('subtitle-$subtitle'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: EmisorColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        )
        .slideY(
          begin: 0.04,
          end: 0,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
  }
}

/// Píldora con el estado de la red local.
class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.animate,
  });

  final String label;
  final Color color;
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
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: EmisorColors.textSecondary,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
