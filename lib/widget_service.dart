import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

class WidgetService {
  WidgetService._();

  static const String appGroupId = 'group.com.example.health_monitor_app';
  static const String androidPackage = 'com.example.health_monitor_app';

  static const List<String> widgetProviders = [
    'HealthMonitorWidgetProvider',
    'HealthMonitorStepsWidgetProvider',
    'HealthMonitorCaloriesWidgetProvider',
    'HealthMonitorWaterWidgetProvider',
    'HealthMonitorMotivationWidgetProvider',
  ];

  static DateTime? _lastUpdate;
  static bool _isWidgetEnabled = false;

  static DiagnosticsResult diagnostics() {
    final last = _lastUpdate;
    return DiagnosticsResult(
      canUseWidgets:
          kIsWeb == false && defaultTargetPlatform == TargetPlatform.android,
      isWidgetEnabled: _isWidgetEnabled,
      lastUpdate: last,
      lastUpdateLabel: last != null ? _formatDateTime(last) : 'nunca',
    );
  }

  static String _formatDateTime(DateTime t) {
    final months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    return '${t.day.toString().padLeft(2, '0')} ${months[t.month - 1]} ${t.year} '
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  /// Prepara el grupo de app y registra el callback que permite a los
  /// widgets comunicarse con la app SIN tenerla abierta.
  /// Los errores se registran pero nunca rompen la app.
  static Future<void> initializeInteractivity() async {
    try {
      await HomeWidget.setAppGroupId(appGroupId);
      await HomeWidget.registerInteractivityCallback(backgroundCallback);
      _lastUpdate = DateTime.now();
      _isWidgetEnabled = true;
    } catch (error) {
      debugPrint('Widget interactivity no disponible: $error');
    }
  }

  /// Punto de entrada cuando el usuario interactúa con el widget con la
  /// app cerrada: el engine arranca en segundo plano, guarda datos y
  /// vuelve a pintar los widgets.
  @pragma('vm:entry-point')
  static Future<void> backgroundCallback(Uri? uri) async {
    try {
      if (uri != null && uri.host == 'addwater') {
        final stored = await _readDoubleOrZero('waterLiters');
        final updated = (stored + 0.25).clamp(0.0, 5.0);
        await HomeWidget.saveWidgetData<String>(
          'waterLiters',
          updated.toStringAsFixed(2),
        );
      }
      if (uri != null && uri.host == 'sync') {
        await HomeWidget.saveWidgetData<String>(
          'motivation',
          motivationalMessage(DateTime.now()),
        );
      }
      for (final widgetName in widgetProviders) {
        await HomeWidget.updateWidget(androidName: widgetName);
      }
      _lastUpdate = DateTime.now();
      _isWidgetEnabled = true;
    } catch (error) {
      debugPrint('Widget callback falló: $error');
    }
  }

  static Future<double> _readDoubleOrZero(String key) async {
    try {
      final value = await HomeWidget.getWidgetData<String>(key);
      return double.tryParse(value ?? '') ?? 0.0;
    } catch (_) {
      return 0.0;
    }
  }

  static String motivationalMessage(DateTime time) {
    final hour = time.hour;
    if (hour < 12) return 'Empieza con calma y cuida tu energía.';
    if (hour < 18) return 'Cada paso cuenta. Sigue a tu ritmo.';
    return 'Cierra el día reconociendo tus pequeños avances.';
  }

  /// Guarda y actualiza las métricas que consumen los widgets de Android.
  static Future<void> updateHealthWidgets({
    required int steps,
    required double kilometers,
    required double calories,
    required double waterLiters,
  }) async {
    try {
      await HomeWidget.saveWidgetData<int>('steps', steps);
      await HomeWidget.saveWidgetData<String>(
        'kilometers',
        kilometers.toStringAsFixed(1),
      );
      await HomeWidget.saveWidgetData<String>(
        'calories',
        calories.toStringAsFixed(0),
      );
      await HomeWidget.saveWidgetData<String>(
        'waterLiters',
        waterLiters.toStringAsFixed(2),
      );
      await HomeWidget.saveWidgetData<String>(
        'motivation',
        motivationalMessage(DateTime.now()),
      );
      for (final widgetName in widgetProviders) {
        await HomeWidget.updateWidget(androidName: widgetName);
      }
      _lastUpdate = DateTime.now();
      _isWidgetEnabled = true;
    } catch (error) {
      debugPrint('No se pudieron sincronizar los widgets: $error');
    }
  }

  /// Último momento en que los widgets se sincronizaron correctamente.
  static DateTime? get lastUpdate => _lastUpdate;

  /// ¿La app pudo inicializar el entorno de widgets?
  static bool get isWidgetEnabled => _isWidgetEnabled;

  /// Fuerza un refresco inmediato de todos los widgets del launcher
  /// usando los datos ya guardados (sin necesidad de abrir la app).
  static Future<void> updateAllWidgetsNow() async {
    try {
      await HomeWidget.setAppGroupId(appGroupId);
      await HomeWidget.saveWidgetData<String>(
        'motivation',
        motivationalMessage(DateTime.now()),
      );
      for (final widgetName in widgetProviders) {
        await HomeWidget.updateWidget(androidName: widgetName);
      }
      _lastUpdate = DateTime.now();
      _isWidgetEnabled = true;
    } catch (error) {
      debugPrint('No se pudieron refrescar los widgets: $error');
    }
  }

  /// Resetea los contadores de los widgets a cero (nueva cuenta).
  static Future<void> resetWidgets() => updateHealthWidgets(
    steps: 0,
    kilometers: 0,
    calories: 0,
    waterLiters: 0,
  );
}

class DiagnosticsResult {
  final bool canUseWidgets;
  final bool isWidgetEnabled;
  final DateTime? lastUpdate;
  final String lastUpdateLabel;

  const DiagnosticsResult({
    required this.canUseWidgets,
    required this.isWidgetEnabled,
    required this.lastUpdate,
    required this.lastUpdateLabel,
  });
}
