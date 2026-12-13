import 'package:material_ui/material_ui.dart';

/// Marco transparente y de altura fija de las tarjetas centrales del emisor.
///
/// No pinta fondo ni borde: el degradado de la pantalla se ve a través para que
/// los paneles no parezcan tarjetas cerradas.
class PanelFrame extends StatelessWidget {
  const PanelFrame({
    super.key,
    required this.header,
    required this.body,
    required this.footer,
  });

  /// Altura constante de las tarjetas centrales (descubrimiento y streaming).
  static const double height = 372;

  final Widget header;
  final Widget body;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          children: [
            header,
            Expanded(child: body),
            footer,
          ],
        ),
      ),
    );
  }
}
