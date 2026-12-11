import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';

/// Barra superior de la pantalla del emisor.
///
/// Muestra el nombre de la app con su bajada y el indicador de red, además del
/// botón para cerrar la conexión cuando hay un receptor.
class EmisorAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EmisorAppBar({
    super.key,
    required this.hasReceiver,
    required this.isBusy,
    required this.onCloseConnection,
  });

  final bool hasReceiver;
  final bool isBusy;
  final VoidCallback onCloseConnection;

  @override
  Size get preferredSize => const Size.fromHeight(96);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      toolbarHeight: 96,
      titleSpacing: 24,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Vox',
            style: theme.textTheme.headlineLarge?.copyWith(
              color: EmisorColors.textPrimary,
              fontSize: 34,
              height: 1.05,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Use your phone as a wireless mic.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: EmisorColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ).animate().fadeIn(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      ).slideY(
        begin: -0.06,
        end: 0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      ),
      actions: [
        if (hasReceiver)
          IconButton(
            onPressed: isBusy ? null : onCloseConnection,
            tooltip: 'Close connection',
            icon: const Icon(Icons.link_off),
          ),
        const Padding(
          padding: EdgeInsets.only(right: 24, left: 4),
          child: _WifiBadge(),
        ),
      ],
    );
  }
}

/// Indicador de que la app usa la red WiFi local.
class _WifiBadge extends StatelessWidget {
  const _WifiBadge();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: EmisorColors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: EmisorColors.accent.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.wifi,
            size: 14,
            color: EmisorColors.accent.withValues(alpha: 0.85),
          ),
          const SizedBox(width: 6),
          Text(
            'Wi-Fi',
            style: theme.textTheme.labelSmall?.copyWith(
              color: EmisorColors.accent.withValues(alpha: 0.85),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(
      duration: const Duration(milliseconds: 450),
      delay: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    ).scale(
      begin: const Offset(0.92, 0.92),
      end: const Offset(1, 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
    );
  }
}
