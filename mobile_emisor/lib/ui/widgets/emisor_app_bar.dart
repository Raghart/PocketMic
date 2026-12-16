import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';

/// Barra superior de la pantalla del emisor.
class EmisorAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EmisorAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(96);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      toolbarHeight: 96,
      titleSpacing: 24,
      title:
          Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) =>
                        EmisorColors.titleGradient.createShader(bounds),
                    child: Text(
                      'PocketMic',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: EmisorColors.textPrimary,
                        fontSize: 34,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Use your phone as a wireless mic.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: EmisorColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              )
              .animate()
              .fadeIn(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
              )
              .slideY(
                begin: -0.06,
                end: 0,
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
              ),
    );
  }
}
