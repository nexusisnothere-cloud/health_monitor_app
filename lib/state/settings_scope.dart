import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';

/// Preferencias visuales que la persona puede configurar en "Personalización".
class AppSettings {
  final ThemeMode themeMode;
  final Color seedColor;
  final bool amoled;
  final bool useSystemColor;

  /// [EXPERIMENTAL] Modo "Liquid Glass" (estilo iOS 26): superficies
  /// translúcidas con desenfoque en las tarjetas principales.
  final bool glassMode;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.seedColor = AppColors.seed,
    this.amoled = false,
    this.useSystemColor = false,
    this.glassMode = false,
  });

  static const AppSettings defaults = AppSettings();

  AppSettings copyWith({
    ThemeMode? themeMode,
    Color? seedColor,
    bool? amoled,
    bool? useSystemColor,
    bool? glassMode,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      seedColor: seedColor ?? this.seedColor,
      amoled: amoled ?? this.amoled,
      useSystemColor: useSystemColor ?? this.useSystemColor,
      glassMode: glassMode ?? this.glassMode,
    );
  }

  Map<String, dynamic> toMap() => {
    'themeMode': themeMode.name,
    'seedColor': seedColor.toARGB32(),
    'amoled': amoled,
    'useSystemColor': useSystemColor,
    'glassMode': glassMode,
  };

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    final modeName = map['themeMode'] as String? ?? 'system';
    final mode = ThemeMode.values.firstWhere(
      (value) => value.name == modeName,
      orElse: () => ThemeMode.system,
    );
    final rawSeed = map['seedColor'];
    return AppSettings(
      themeMode: mode,
      seedColor: rawSeed is int ? Color(rawSeed) : AppColors.seed,
      amoled: (map['amoled'] as bool?) ?? false,
      useSystemColor: (map['useSystemColor'] as bool?) ?? false,
      glassMode: (map['glassMode'] as bool?) ?? false,
    );
  }
}


/// Expone los ajustes y sus mutadores a todo el árbol de widgets.
/// Es un [InheritedWidget] para que cualquier sección pueda leer y cambiar
/// la personalización sin pasar callbacks manualmente.
class SettingsScope extends InheritedWidget {
  final ThemeMode themeMode;
  final Color seedColor;
  final bool amoled;
  final bool useSystemColor;

  /// [EXPERIMENTAL] interruptor del modo "Liquid Glass".
  final bool glassMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Color> onSeedColorChanged;
  final ValueChanged<bool> onAmoledChanged;
  final ValueChanged<bool> onUseSystemColorChanged;
  final ValueChanged<bool>? onGlassModeChanged;

  const SettingsScope({
    super.key,
    required this.themeMode,
    required this.seedColor,
    required this.amoled,
    required this.useSystemColor,
    this.glassMode = false,
    required this.onThemeModeChanged,
    required this.onSeedColorChanged,
    required this.onAmoledChanged,
    required this.onUseSystemColorChanged,
    this.onGlassModeChanged,
    required super.child,
  });

  AppSettings get settings => AppSettings(
    themeMode: themeMode,
    seedColor: seedColor,
    amoled: amoled,
    useSystemColor: useSystemColor,
    glassMode: glassMode,
  );

  static SettingsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>();

  static SettingsScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'Falta SettingsScope sobre este widget.');
    return scope!;
  }

  @override
  bool updateShouldNotify(SettingsScope oldWidget) {
    return themeMode != oldWidget.themeMode ||
        seedColor != oldWidget.seedColor ||
        amoled != oldWidget.amoled ||
        useSystemColor != oldWidget.useSystemColor ||
        glassMode != oldWidget.glassMode;
  }
}
