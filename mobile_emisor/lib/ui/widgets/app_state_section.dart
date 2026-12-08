import 'package:material_ui/material_ui.dart';

import '../emisor_state.dart';

/// Sección compacta que resume el estado actual de la app para el usuario.
class AppStateSection extends StatelessWidget {
  const AppStateSection({super.key, required this.state});

  final EmisorState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color, label) = switch (state) {
      EmisorState.disconnected => (
        Icons.wifi_off,
        theme.colorScheme.outline,
        'Disconnected',
      ),
      EmisorState.searching => (
        Icons.wifi_find,
        theme.colorScheme.primary,
        'Searching',
      ),
      EmisorState.connected => (Icons.link, Colors.green, 'Connected'),
      EmisorState.streaming => (Icons.graphic_eq, Colors.red, 'Streaming'),
      EmisorState.reconnecting => (Icons.sync, Colors.orange, 'Reconnecting'),
      EmisorState.error => (
        Icons.error_outline,
        theme.colorScheme.error,
        'Error',
      ),
    };

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'APP STATUS',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.outline,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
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
