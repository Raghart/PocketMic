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
                      const Icon(LucideIcons.search, size: 24),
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
            _RecordButton(
              isRecording: isRecording,
              onPressed: isBusy || reconnecting ? null : onToggleRecording,
            ),
            const SizedBox(width: 56),
          ],
        ),
      ],
    );
  }
}

/// Botón circular de grabación con degradado, halo pulsante y respuesta al
/// pulsar, para invitar a iniciar o detener la transmisión.
class _RecordButton extends StatefulWidget {
  const _RecordButton({
    required this.isRecording,
    required this.onPressed,
  });

  final bool isRecording;
  final VoidCallback? onPressed;

  @override
  State<_RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<_RecordButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _updatePulse();
  }

  @override
  void didUpdateWidget(covariant _RecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onPressed != widget.onPressed ||
        oldWidget.isRecording != widget.isRecording) {
      _updatePulse();
    }
  }

  void _updatePulse() {
    if (widget.onPressed == null) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final gradient = widget.isRecording
        ? EmisorColors.recordingGradient
        : EmisorColors.recordGradient;
    final glow = widget.isRecording ? EmisorColors.error : EmisorColors.record;
    const size = 96.0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (enabled)
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final t = Curves.easeOut.transform(_pulse.value);
                return Opacity(
                  opacity: (1 - t) * 0.55,
                  child: Transform.scale(
                    scale: 1 + t * 0.28,
                    child: child,
                  ),
                );
              },
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: glow, width: 2),
                ),
              ),
            ),
          AnimatedScale(
            scale: _pressed && enabled ? 0.94 : 1,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              width: size,
              height: size,
              duration: const Duration(milliseconds: 220),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: enabled
                    ? gradient
                    : const LinearGradient(
                        colors: [
                          EmisorColors.surfaceRaised,
                          EmisorColors.surface,
                        ],
                      ),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: glow.withValues(alpha: 0.45),
                          blurRadius: 28,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onPressed,
                  onHighlightChanged: (highlighted) {
                    if (_pressed != highlighted) {
                      setState(() => _pressed = highlighted);
                    }
                  },
                  customBorder: const CircleBorder(),
                  splashColor: EmisorColors.textPrimary.withValues(alpha: 0.18),
                  highlightColor: EmisorColors.textPrimary.withValues(
                    alpha: 0.08,
                  ),
                  child: Center(
                    child: Icon(
                      widget.isRecording
                          ? LucideIcons.square
                          : LucideIcons.mic,
                      size: 40,
                      color: enabled
                          ? EmisorColors.textPrimary
                          : EmisorColors.outline,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
