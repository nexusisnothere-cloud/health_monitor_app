import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Servicios para que la app pueda permanecer activa en segundo plano.
/// Android mata o limita apps en segundo plano según el modo de batería;
/// pedimos al usuario cambiar de "Optimizado" a "Sin restricciones".
class BatteryOptimizationService {
  BatteryOptimizationService._();

  static const MethodChannel _channel = MethodChannel(
    'health_monitor_app/battery',
  );

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  /// ¿La app está excluida de la optimización de batería?
  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (!isSupported) return true;
    try {
      return await _channel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          false;
    } catch (error) {
      debugPrint('Batería: no se pudo consultar el estado: $error');
      return false;
    }
  }

  /// Abre el diálogo nativo o los ajustes para pedir "Sin restricciones".
  static Future<void> requestIgnoreBatteryOptimizations() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (error) {
      debugPrint('Batería: no se pudo abrir el diálogo: $error');
    }
  }
}
