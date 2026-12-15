import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';

/// Animación Lottie del logo WiFi del panel de descubrimiento.
class WifiAnimation extends StatelessWidget {
  const WifiAnimation({super.key});

  static const _asset = 'assets/animations/WiFi Connecting.json';

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      _asset,
      fit: BoxFit.contain,
      repeat: true,
      errorBuilder: (context, error, stackTrace) => Center(
        child: Icon(
          Icons.wifi,
          color: EmisorColors.accentBlue,
          size: 64,
        ),
      ),
    );
  }
}
