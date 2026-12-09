import 'dartasync';

import 'package:firebase_analytics/analytics.dart';
import 'package:firebase_analytics/observer.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:health_monitor_app/core/app_config.dart';
import 'package:health_monitor_app/models/user_profile.dart';

/// Servicio de Analytics que envía eventos a:
/// 1. Firebase Analytics (panel de Google)
/// 2. Firestore colección analytics_events (para lectura desde la app)
/// 3. SharedPreferences (respaldo local si no hay red)
class AnalyticsService {
  AnalyticsService._();

  static late final AnalyticsAnalytics _analytics;
  static late final AnalyticsObserver? _observer;

  /// Inicializar Firebase Analytics y configurar observer
  static Future<void> init() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _analytics = AnalyticsAnalytics();
    _observer = AnalyticsObserver(
      analytics: _analytics,
      name: 'vitals_app',
      // Eventos personalizados que queremos trackear
      existingMeasurementIds: [],
    );
  }

  /// Eventos de usuario

  /// Inicio de sesión con método especificado
  static Future<void> logLogin({required String method}) async {
    await _analytics.logLogin(method: method);
    await _fireStoreEvent('login', {'method': method});
  }

  /// Registro de nueva cuenta
  static Future<void> logRegister({required String method}) async {
    await _analytics.logRegister(method: method);
    await _fireStoreEvent('register', {'method': method});
  }

  /// Pasos guardados del día
  static Future<void> logStepsSaved({
    required int steps,
    required int dailyGoal,
  }) async {
    await _analytics.logLogin(method: 'steps_saved'); // Usando evento genérico
    await _fireStoreEvent('steps_saved', {
      'steps': steps,
      'dailyGoal': dailyGoal,
    });
  }

  /// Agua añadida
  static Future<void> logWaterAdded({required double liters}) async {
    await _fireStoreEvent('water_added', {'liters': liters});
  }

  /// Sueño registrado
  static Future<void> logSleepLogged({
    required double hoursSlept,
    required String quality,
  }) async {
    await _fireStoreEvent('sleep_logged', {
      'hoursSlept': hoursSlept,
      'quality': quality,
    });
  }

  /// Recordatorio activado/desactivado
  static Future<void> logReminderEnabled({
    required bool enabled,
  }) async {
    await _fireStoreEvent('reminder_enabled', {'enabled': enabled});
  }

  /// Actualización verificada
  static Future<void> logUpdateChecked() async {
    await _fireStoreEvent('update_checked', {});
  }

  /// Perfil actualizado
  static Future<void> logProfileUpdated({
    required UserProfile profile,
  }) async {
    await _fireStoreEvent('profile_updated', {
      'userId': profile.id,
      'name': profile.name,
    });
  }

  /// Meta actualizada
  static Future<void> logGoalUpdated({
    required int goalType,
    required int targetValue,
  }) async {
    await _fireStoreEvent('goal_updated', {
      'goalType': goalType,
      'targetValue': targetValue,
    });
  }

  /// Vista de pantalla
  static Future<void> logScreenView({
    required String screenName,
  }) async {
    await _analytics.setCurrentScreen(
      screenName: screenName,
      screenClass: screenName,
    );
    await _fireStoreEvent('screen_view', {'screenName': screenName});
  }

  /// Evento personalizable
  static Future<void> logEvent({
    required String name,
    required Map<String, dynamic> parameters,
  }) async {
    await _analytics.logEvent(name: name, parameters: parameters);
    await _fireStoreEvent(name, parameters);
  }

  /// Obtener eventos guardados localmente (respaldo)
  static List<Map<String, dynamic>> getLocalEvents() {
    // En una implementación real, esto leería de SharedPreferences
    // Por ahora retornamos lista vacía
    return [];
  }

  /// Limpiar eventos locales
  static void clearLocalEvents() {
    // Limpiar SharedPreferences
  }

  /// Método auxiliar para escribir en Firestore
  static Future<void> _fireStoreEvent(
    String name,
    Map<String, dynamic> parameters,
  ) async {
    try {
      final uid = FirebaseService.currentUser?.uid ?? 'anonymous';
      await FirebaseFirestore.instance
          .collection('analytics_events')
          .add({
        'name': name,
        'parameters': parameters,
        'userId': uid,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error writing analytics event to Firestore: $e');
    }
  }
}