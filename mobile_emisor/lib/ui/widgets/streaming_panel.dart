import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';
import '../emisor_state.dart';
import '../streaming_time.dart';
import 'status_pill.dart';
import 'voice_input_visual.dart';

/// Panel central mientras hay un receptor: estado del micrófono, visual de
/// entrada de voz y tiempo de streaming en una sola tarjeta.
class StreamingPanel extends StatelessWidget {
  const StreamingPanel({
    super.key,
    required this.state,
    required this.elapsed,
  });

  final EmisorState state;

  /// Tiempo acumulado de streaming; se congela al reconectar.
  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, pillColor, visualColor, isActive) = switch (state) {
      EmisorState.streaming => (
        'Streaming',
        EmisorColors.accent,
        EmisorColors.accent,
        true,
      ),
      EmisorState.reconnecting => (
        'Reconnecting',
        EmisorColors.warning,
        EmisorColors.warning,
        false,
      ),
      _ => (
        'Standby',
        EmisorColors.accent,
        EmisorColors.accent,
        false,
      ),
    };

    return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'VOICE INPUT',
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
                    StatusPill(
                      label: label,
                      color: pillColor,
                      animate: isActive,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                VoiceInputVisual(color: visualColor, isActive: isActive),
                const SizedBox(height: 6),
                Text(
                  formatStreamingDuration(elapsed),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: EmisorColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Streaming time',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: EmisorColors.textSecondary,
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
