import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/emisor_theme.dart';

/// Animación Lottie del logo WiFi del panel de descubrimiento.
///
/// El JSON trae el icono blanco sobre un círculo con degradado azul y anillos
/// que se expanden en bucle. Si el asset no se puede cargar se muestra un
/// icono estático para no dejar el panel vacío.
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
