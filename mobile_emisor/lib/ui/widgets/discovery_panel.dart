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
    this.errorTitle,
  });

  final EmisorState state;
  final String? message;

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

    return PanelFrame(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // La animación se encoge si el texto del error ocupa más espacio,
          // para mantener la altura fija del panel sin desbordar.
          final dimension = math.min(
            280.0,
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
          Text(
            'Use your phone as a wireless mic.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: EmisorColors.textSecondary,
              height: 1.4,
            ),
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
              style: theme.textTheme.bodySmall?.copyWith(
                color: EmisorColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
