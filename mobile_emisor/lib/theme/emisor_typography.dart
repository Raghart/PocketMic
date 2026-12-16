import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Tipografía del emisor: solo tres familias, cada una con un papel claro.
abstract final class EmisorTypography {
  /// Construye el `TextTheme` del emisor sobre el [base] de Material.
  static TextTheme textTheme(TextTheme base) {
    final body = GoogleFonts.manropeTextTheme(base);
    return body.copyWith(
      displayLarge: brand(body.displayLarge),
      displayMedium: timer(body.displayMedium),
      displaySmall: brand(body.displaySmall),
      headlineLarge: brand(body.headlineLarge),
      headlineMedium: brand(body.headlineMedium),
      headlineSmall: brand(body.headlineSmall),
      titleLarge: brand(body.titleLarge),
      titleMedium: brand(body.titleMedium),
      titleSmall: brand(body.titleSmall),
    );
  }

  /// Títulos y encabezados (Space Grotesk).
  static TextStyle brand(TextStyle? base) =>
      GoogleFonts.spaceGrotesk(textStyle: base, fontWeight: FontWeight.w700);

  /// Cronómetro (Barlow Condensed).
  static TextStyle timer(TextStyle? base) =>
      GoogleFonts.barlowCondensed(textStyle: base, fontWeight: FontWeight.w700);

  /// Texto de apoyo, botones y etiquetas (Manrope).
  static TextStyle body(TextStyle? base) =>
      GoogleFonts.manrope(textStyle: base);
}
