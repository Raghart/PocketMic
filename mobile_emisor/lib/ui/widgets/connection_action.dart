import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
    required this.onCloseConnection,
  });

  final EmisorState state;
  final bool isBusy;
  final VoidCallback onConnect;
  final VoidCallback onToggleRecording;
  final VoidCallback onCloseConnection;

  @override
  Widget build(BuildContext context) {
    final isRecording = state == EmisorState.streaming;
    final reconnecting = state == EmisorState.reconnecting;
    final hasReceiver =
        state == EmisorState.connected ||
        state == EmisorState.streaming ||
        reconnecting;

    if (!hasReceiver) {
      final connecting = state == EmisorState.searching;
      final label = connecting ? 'Searching…' : 'Find a receiver';
      return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: connecting || isBusy ? null : onConnect,
                style: FilledButton.styleFrom(
                  shape: const StadiumBorder(),
                  backgroundColor: EmisorColors.accentBlue,
                  foregroundColor: EmisorColors.background,
                  disabledBackgroundColor: EmisorColors.surfaceRaised,
                  disabledForegroundColor: EmisorColors.outline,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 18,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (connecting)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(Icons.search, size: 24),
                    const SizedBox(width: 10),
                    Text(label),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          )
          .animate()
          .fadeIn(
            duration: const Duration(milliseconds: 400),
            delay: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
          )
          .slideY(
            begin: 0.12,
            end: 0,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
          );
    }

    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          reconnecting
              ? 'Reconnecting…'
              : isRecording
              ? 'Tap to stop'
              : 'Tap to record',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: EmisorColors.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        // El botón de desconexión va a la izquierda y el espacio de la derecha
        // lo equilibra, para que el botón de grabar siga centrado.
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _DisconnectButton(onPressed: isBusy ? null : onCloseConnection),
            const SizedBox(width: 16),
            SizedBox(
              width: 96,
              height: 96,
              child: FilledButton(
                onPressed: isBusy || reconnecting ? null : onToggleRecording,
                style: FilledButton.styleFrom(
                  shape: const CircleBorder(),
                  backgroundColor: isRecording
                      ? EmisorColors.error
                      : EmisorColors.record,
                  foregroundColor: EmisorColors.background,
                ),
                child: Icon(isRecording ? Icons.stop : Icons.mic, size: 40),
              ),
            ),
            const SizedBox(width: 56),
          ],
        ),
      ],
    );
  }
}

/// Botón pequeño y apartado para cerrar la conexión
class _DisconnectButton extends StatelessWidget {
  const _DisconnectButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Close connection',
      icon: const Icon(LucideIcons.wifiOff, size: 18),
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 40),
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        foregroundColor: EmisorColors.danger,
        disabledForegroundColor: EmisorColors.outline,
        backgroundColor: EmisorColors.dangerSurface,
        disabledBackgroundColor: EmisorColors.surface,
        side: BorderSide(
          color: onPressed == null
              ? EmisorColors.border
              : EmisorColors.danger.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}
