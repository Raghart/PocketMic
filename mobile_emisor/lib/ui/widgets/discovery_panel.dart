import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';
import '../emisor_state.dart';
import 'panel_frame.dart';
import 'receiver_radar.dart';
import 'status_pill.dart';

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

    return PanelFrame(
      header: Row(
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
          StatusPill(label: badge, color: badgeColor, animate: searching),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // El radar se encoge si el texto del error ocupa más espacio, para
          // mantener la altura fija del panel sin desbordar.
          final dimension = math.min(
            192.0,
            math.min(constraints.maxWidth, constraints.maxHeight),
          );
          return Center(
            child: SizedBox.square(
              dimension: dimension,
              child: ReceiverRadar(color: radarColor, icon: icon),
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
    );
  }
}
