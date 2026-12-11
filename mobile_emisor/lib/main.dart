import 'package:material_ui/material_ui.dart';

import 'theme/emisor_theme.dart';
import 'ui/emisor_page.dart';

void main() {
  runApp(const EmisorApp());
}

class EmisorApp extends StatelessWidget {
  const EmisorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emisor',
      debugShowCheckedModeBanner: false,
      theme: EmisorTheme.dark,
      home: const EmisorPage(),
    );
  }
}
