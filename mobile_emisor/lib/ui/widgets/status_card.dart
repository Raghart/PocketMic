import 'package:material_ui/material_ui.dart';

import '../emisor_state.dart';

/// Tarjeta con el detalle de la conexión o del último error.
class StatusCard extends StatelessWidget {
  const StatusCard({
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
    final (icon, color, title) = switch (state) {
      EmisorState.searching => (
        Icons.wifi_find,
        theme.colorScheme.primary,
        'Checking receiver…',
      ),
      EmisorState.connected => (
        Icons.check_circle,
        Colors.green,
        'Connection established',
      ),
      EmisorState.streaming => (
        Icons.graphic_eq,
        Colors.red,
        'Streaming audio',
      ),
      EmisorState.reconnecting => (
        Icons.sync,
        Colors.orange,
        'Connection lost',
      ),
      EmisorState.error => (
        Icons.error_outline,
        theme.colorScheme.error,
        errorTitle ?? 'Something went wrong',
      ),
      EmisorState.disconnected => (
        Icons.wifi_off,
        theme.colorScheme.outline,
        'Disconnected',
      ),
    };

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: color),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleLarge),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
