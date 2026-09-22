import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../battery_optimization_service.dart';

/// Controla el servicio de Android que mantiene la app activa en segundo
/// plano: lee el podómetro del sistema, actualiza los widgets del launcher
/// y puede lanzar la notificación de felicitación aunque la app esté cerrada.
class BackgroundService {
  BackgroundService._();

  static const MethodChannel _channel = MethodChannel(
    'health_monitor_app/background',
  );

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  /// Arranca el servicio en primer plano con tipo "salud".
  /// Requiere que la app esté sin restricciones de batería para sobrevivir.
  static Future<bool> start({
    required int dailyGoal,
    required int weeklyGoal,
    required int monthlyGoal,
  }) async {
    if (!isSupported) return false;
    try {
      final started =
          await _channel.invokeMethod<bool>('startBackgroundService', {
            'dailyGoal': dailyGoal,
            'weeklyGoal': weeklyGoal,
            'monthlyGoal': monthlyGoal,
          }) ??
          false;
      return started;
    } catch (error) {
      debugPrint('Segundo plano: no se pudo iniciar el servicio: $error');
      return false;
    }
  }

  /// Detiene el servicio en segundo plano.
  static Future<void> stop() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('stopBackgroundService');
    } catch (error) {
      debugPrint('Segundo plano: no se pudo detener el servicio: $error');
    }
  }

  /// ¿El servicio sigue activo?
  static Future<bool> isRunning() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('isBackgroundServiceRunning') ??
          false;
    } catch (error) {
      debugPrint('Segundo plano: no se pudo consultar el estado: $error');
      return false;
    }
  }

  /// Pasos del día contados por el sensor del sistema (con la app abierta
  /// o cerrada). 0 si aún no hay lectura.
  static Future<int> readTodaySteps() async {
    if (!isSupported) return 0;
    try {
      return await _channel.invokeMethod<int>('readTodaySteps') ?? 0;
    } catch (error) {
      debugPrint('Segundo plano: no se pudieron leer los pasos: $error');
      return 0;
    }
  }

  /// Flujo completo de habilitación: primero el permiso de batería del
  /// administrador de Android (optimizado → sin restricciones) y después
  /// el arranque del servicio.
  static Future<void> enableWithoutRestrictions({
    required int dailyGoal,
    required int weeklyGoal,
    required int monthlyGoal,
  }) async {
    if (!isSupported) return;
    if (!await BatteryOptimizationService.isIgnoringBatteryOptimizations()) {
      await BatteryOptimizationService.requestIgnoreBatteryOptimizations();
    }
    await start(
      dailyGoal: dailyGoal,
      weeklyGoal: weeklyGoal,
      monthlyGoal: monthlyGoal,
    );
  }
}
