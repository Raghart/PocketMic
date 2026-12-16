import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'emisor_typography.dart';

/// Paleta oscura del emisor
abstract final class EmisorColors {
  /// Fondo general de la app (morado oscuro con toque de negro).
  static const background = Color(0xFF0C0614);

  /// Degradado de fondo: morado profundo arriba que cae a negro abajo.
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3A1361), Color(0xFF22103A), background],
    stops: [0, 0.55, 1],
  );

  /// Superficie de controles y contenedores secundarios.
  static const surface = Color(0xFF1C1030);

  /// Superficie elevada para estados deshabilitados o resaltados sutiles.
  static const surfaceRaised = Color(0xFF26163F);

  /// Borde sutil de controles y contenedores.
  static const border = Color(0xFF3B2755);

  /// Acento lima del diseño (botón principal y estados activos).
  static const accent = Color(0xFFD8FC76);

  /// Acento azul para la red, el botón **Find a receiver** y acciones
  /// secundarias: guía la búsqueda de conexión sin competir con el morado.
  static const accentBlue = Color(0xFF8AB4FF);

  /// Rojo de salida para **Close connection**: color cálido que avisa de que
  /// la acción abandona la conexión/app, distinto del azul de buscar.
  static const danger = Color(0xFFFF7E8F);

  /// Fondo tenue teñido del rojo de salida para el botón de desconexión.
  static const dangerSurface = Color(0xFF3A1B2E);

  /// Color del botón de grabación en reposo; violeta claro que armoniza con
  /// el degradado morado y negro del fondo.
  static const record = Color(0xFFB794F6);

  /// Degradado del botón de grabación en reposo: violeta profundo y elegante
  /// que cae a ciruela, con contraste suficiente para el icono blanco.
  static const recordGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B5CF6), Color(0xFF5A2CA8)],
  );

  /// Degradado del botón mientras graba: rojo vivo que invita a detener.
  static const recordingGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9AA5), Color(0xFFE0455C)],
  );

  /// Texto principal.
  static const textPrimary = Color(0xFFF5F7FA);

  /// Degradado del título de marca en la pantalla inicial.
  static const titleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF5F7FA), Color(0xFFB4CCFF)],
  );

  /// Texto secundario.
  static const textSecondary = Color(0xFF8B94A7);

  /// Texto terciario, etiquetas y elementos de bajo contraste.
  static const outline = Color(0xFF5C6571);

  /// Avisos que requieren atención sin ser un error.
  static const warning = Color(0xFFF5C451);

  /// Errores y estado de grabación activa.
  static const error = Color(0xFFFF6B6B);
}

/// Tema único de la app, centralizado para no repetir colores en los widgets.
abstract final class EmisorTheme {
  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: EmisorColors.accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: EmisorColors.accent,
      onPrimary: EmisorColors.background,
      secondary: EmisorColors.accent,
      onSecondary: EmisorColors.background,
      surface: EmisorColors.background,
      onSurface: EmisorColors.textPrimary,
      onSurfaceVariant: EmisorColors.textSecondary,
      surfaceContainerHighest: EmisorColors.surface,
      outline: EmisorColors.outline,
      error: EmisorColors.error,
      onError: EmisorColors.background,
    );

    final base = ThemeData(
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: EmisorColors.background,
    );
    final textTheme = EmisorTypography.textTheme(
      base.textTheme,
    ).apply(
      bodyColor: EmisorColors.textPrimary,
      displayColor: EmisorColors.textPrimary,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: EmisorColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: EmisorColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: EmisorColors.textSecondary),
        actionsIconTheme: const IconThemeData(color: EmisorColors.textSecondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: EmisorColors.accent,
          foregroundColor: EmisorColors.background,
          disabledBackgroundColor: EmisorColors.surfaceRaised,
          disabledForegroundColor: EmisorColors.outline,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: EmisorTypography.body(
            const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      iconTheme: const IconThemeData(color: EmisorColors.textSecondary),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: EmisorColors.accent,
      ),
      textTheme: textTheme,
    );
  }
}
