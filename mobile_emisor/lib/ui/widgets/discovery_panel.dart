import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';
import '../emisor_state.dart';
import 'panel_frame.dart';
import 'wifi_animation.dart';

/// Panel central que se muestra mientras no hay un receptor conectado.
class DiscoveryPanel extends StatelessWidget {
  const DiscoveryPanel({
    super.key,
    required this.state,
    required this.message,
    this.messageIsError = false,
    this.errorTitle,
  });

  final EmisorState state;
  final String? message;

  /// Si el mensaje de estado es un error y debe resaltarse en rojo.
  final bool messageIsError;

  /// Título específico del último error, ya libre de detalles técnicos.
  final String? errorTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = switch (state) {
      EmisorState.searching => 'Looking for a receiver',
      EmisorState.error => errorTitle ?? 'Something went wrong',
      _ => 'PocketMic',
    };
    final tip = message ??
        'Connect to the nearest receiver on your local Wi-Fi.';
    final isBrandTitle = title == 'PocketMic';
    final secondaryStyle = theme.textTheme.bodyMedium?.copyWith(
      color: EmisorColors.textSecondary,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      height: 1.4,
    );
    // El detalle del error resalta en rojo; el resto de textos sigue en gris.
    final messageStyle = state == EmisorState.error || messageIsError
        ? secondaryStyle?.copyWith(color: EmisorColors.error)
        : secondaryStyle;
    final titleStyle = theme.textTheme.titleLarge?.copyWith(
      color: EmisorColors.textPrimary,
      fontWeight: isBrandTitle ? FontWeight.w700 : FontWeight.w600,
      fontSize: isBrandTitle ? 42 : 24,
      height: 1.05,
      letterSpacing: isBrandTitle ? -1.4 : -0.2,
    );

    final titleText = Text(
      title,
      key: ValueKey('title-$title'),
      textAlign: TextAlign.center,
      style: titleStyle,
    );

    return PanelFrame(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // La animación se encoge si el texto del error ocupa más espacio,
          // para mantener la altura fija del panel sin desbordar.
          final dimension = math.min(
            240.0,
            math.min(constraints.maxWidth, constraints.maxHeight),
          );
          return Center(
            child: SizedBox.square(
              dimension: dimension,
              child: const WifiAnimation(),
            ),
          );
        },
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: isBrandTitle
                ? ShaderMask(
                    key: ValueKey('title-$title'),
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) =>
                        EmisorColors.titleGradient.createShader(bounds),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: titleStyle,
                    ),
                  )
                : titleText,
          ),
          const SizedBox(height: 10),
          Text(
            'Use your phone as a wireless mic.',
            textAlign: TextAlign.center,
            style: secondaryStyle,
          ),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: Text(
              tip,
              key: ValueKey('tip-$tip'),
              textAlign: TextAlign.center,
              style: messageStyle,
            ),
          ),
        ],
      ),
    );
  }
}
