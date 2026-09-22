import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../core/app_colors.dart';

/// Tema Material 3 Expressive (Android 16 / API 36).
/// Se construye desde un color semilla: el elegido en "Personalización" o el
/// esquema dinámico (Material You) del dispositivo cuando está activado.
class AppTheme {
  AppTheme._();

  static const BorderRadius radiusLarge = BorderRadius.all(Radius.circular(28));
  static const BorderRadius radiusMedium = BorderRadius.all(
    Radius.circular(20),
  );
  static const BorderRadius radiusSmall = BorderRadius.all(Radius.circular(14));

  /// Tema claro. [dynamicScheme] tiene prioridad cuando el sistema entrega
  /// colores Material You.
  static ThemeData light({
    required Color seedColor,
    ColorScheme? dynamicScheme,
    bool amoled = false,
  }) {
    final scheme = dynamicScheme ?? ColorScheme.fromSeed(seedColor: seedColor);
    return _base(scheme, amoled: amoled, brightness: Brightness.light);
  }

  /// Tema oscuro, con soporte de negro puro (AMOLED).
  static ThemeData dark({
    required Color seedColor,
    ColorScheme? dynamicScheme,
    bool amoled = false,
  }) {
    final scheme =
        dynamicScheme ??
        ColorScheme.fromSeed(seedColor: seedColor, brightness: Brightness.dark);
    return _base(scheme, amoled: amoled, brightness: Brightness.dark);
  }

  static ThemeData _base(
    ColorScheme scheme, {
    required bool amoled,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    final surface = amoled && isDark ? Colors.black : scheme.surface;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      scaffoldBackgroundColor: surface,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      textTheme: _textTheme(scheme),
      appBarTheme: _appBarTheme(scheme, isDark),
      cardTheme: _cardTheme(scheme),
      filledButtonTheme: _filledButtonTheme(),
      outlinedButtonTheme: _outlinedButtonTheme(),
      inputDecorationTheme: _inputTheme(scheme),
      chipTheme: _chipTheme(),
      listTileTheme: _listTileTheme(scheme),
      dividerTheme: _dividerTheme(scheme),
      snackBarTheme: _snackBarTheme(scheme),
      bottomSheetTheme: _bottomSheetTheme(scheme),
    );
  }

  // ── Sub-temas extraídos (SRP) ─────────────────────────────────────

  static AppBarTheme _appBarTheme(ColorScheme scheme, bool isDark) {
    return AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
        letterSpacing: 0,
      ),
      systemOverlayStyle: isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    );
  }

  static CardThemeData _cardTheme(ColorScheme scheme) {
    return CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(borderRadius: radiusLarge),
    );
  }

  static FilledButtonThemeData _filledButtonTheme() {
    return FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: const RoundedRectangleBorder(borderRadius: radiusMedium),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }

  static OutlinedButtonThemeData _outlinedButtonTheme() {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: const RoundedRectangleBorder(borderRadius: radiusMedium),
      ),
    );
  }

  static InputDecorationTheme _inputTheme(ColorScheme scheme) {
    return InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      border: const OutlineInputBorder(
        borderRadius: radiusMedium,
        borderSide: BorderSide.none,
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: radiusMedium,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radiusMedium,
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    );
  }

  static ChipThemeData _chipTheme() {
    return ChipThemeData(
      shape: const RoundedRectangleBorder(borderRadius: radiusSmall),
      side: BorderSide.none,
    );
  }

  static ListTileThemeData _listTileTheme(ColorScheme scheme) {
    return ListTileThemeData(
      shape: const RoundedRectangleBorder(borderRadius: radiusMedium),
      iconColor: scheme.onSurfaceVariant,
    );
  }

  static DividerThemeData _dividerTheme(ColorScheme scheme) {
    return DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 24,
    );
  }

  static SnackBarThemeData _snackBarTheme(ColorScheme scheme) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(borderRadius: radiusMedium),
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(color: scheme.onInverseSurface),
    );
  }

  static BottomSheetThemeData _bottomSheetTheme(ColorScheme scheme) {
    return BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      showDragHandle: true,
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    return TextTheme(
      displaySmall: TextStyle(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
        letterSpacing: -0.5,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.45, color: scheme.onSurface),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.4,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: scheme.onSurfaceVariant,
      ),
    );
  }

  /// Acento del perfil usado en gráficas y encabezados.
  static Color accentFor({required bool isFemale, required bool isSenior}) {
    return AppColors.accentFor(isFemale: isFemale, isSenior: isSenior);
  }
}
