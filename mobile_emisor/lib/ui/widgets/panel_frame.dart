import 'package:material_ui/material_ui.dart';

/// Marco común de las tarjetas centrales del emisor.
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
    return Card(
      child: SizedBox(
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
      ),
    );
  }
}
