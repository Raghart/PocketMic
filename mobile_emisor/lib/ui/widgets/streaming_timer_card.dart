import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';
import '../streaming_time.dart';

/// Tarjeta con el tiempo acumulado en streaming.
///
/// Visible desde que hay receptor (`Connected`, en 0:00) y durante toda la
/// sesión de streaming; se congela si la conexión se pierde.
class StreamingTimerCard extends StatelessWidget {
  const StreamingTimerCard({super.key, required this.elapsed});

  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const Icon(
              Icons.timer_outlined,
              color: EmisorColors.outline,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STREAMING TIME',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: EmisorColors.outline,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatStreamingDuration(elapsed),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: EmisorColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
