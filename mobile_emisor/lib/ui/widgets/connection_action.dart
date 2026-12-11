import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';
import '../emisor_state.dart';

/// Botón inferior: conectar con el receptor o iniciar/detener la grabación.
class ConnectionAction extends StatelessWidget {
  const ConnectionAction({
    super.key,
    required this.state,
    required this.isBusy,
    required this.onConnect,
    required this.onToggleRecording,
  });

  final EmisorState state;
  final bool isBusy;
  final VoidCallback onConnect;
  final VoidCallback onToggleRecording;

  @override
  Widget build(BuildContext context) {
    final isRecording = state == EmisorState.streaming;
    final hasReceiver =
        state == EmisorState.connected || state == EmisorState.streaming;

    if (!hasReceiver) {
      final connecting = state == EmisorState.searching;
      final reconnecting = state == EmisorState.reconnecting;
      final waiting = connecting || reconnecting;
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: waiting || isBusy ? null : onConnect,
          icon: waiting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.link),
          label: Text(
            reconnecting
                ? 'Reconnecting…'
                : connecting
                ? 'Connecting…'
                : 'Connect',
          ),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 18),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          isRecording ? 'Tap to stop' : 'Tap to record',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: EmisorColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 96,
          height: 96,
          child: FilledButton(
            onPressed: isBusy ? null : onToggleRecording,
            style: FilledButton.styleFrom(
              shape: const CircleBorder(),
              backgroundColor: isRecording
                  ? EmisorColors.error
                  : EmisorColors.accent,
              foregroundColor: EmisorColors.background,
            ),
            child: Icon(isRecording ? Icons.stop : Icons.mic, size: 40),
          ),
        ),
      ],
    );
  }
}
