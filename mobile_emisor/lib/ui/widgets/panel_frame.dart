import 'package:material_ui/material_ui.dart';

/// Marco transparente y de altura fija de las tarjetas centrales del emisor.
///
/// No pinta fondo ni borde: el degradado de la pantalla se ve a través para que
/// los paneles no parezcan tarjetas cerradas.
class PanelFrame extends StatelessWidget {
  const PanelFrame({
    super.key,
    this.header,
    required this.body,
    required this.footer,
  });

  /// Altura constante de las tarjetas centrales (descubrimiento y streaming).
  static const double height = 420;

  /// Margen horizontal del encabezado y el pie. El cuerpo queda a todo el
  /// ancho para que el visualizador de audio llegue a los bordes de la
  /// pantalla, ya que la pantalla no añade margen horizontal al panel.
  static const double _horizontalInset = 44;

  /// Encabezado opcional; el panel de descubrimiento ya no lo usa.
  final Widget? header;
  final Widget body;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 24),
        child: Column(
          children: [
            if (header != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _horizontalInset,
                ),
                child: header,
              ),
            Expanded(child: body),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _horizontalInset,
              ),
              child: footer,
            ),
          ],
        ),
      ),
    );
  }
}
