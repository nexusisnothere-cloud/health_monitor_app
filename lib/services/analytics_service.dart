import 'dart:convert';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Servicio de analítica de la app VITALS.
///
/// Registra eventos clave (login, pasos, agua, sueño, recordatorios, etc.)
/// usando Firebase Analytics cuando está disponible, y guarda una copia
/// local en SharedPreferences como respaldo para revisar sin conexión.
class AnalyticsService {
  AnalyticsService._();

  static final AnalyticsService instance = AnalyticsService._();

  static FirebaseAnalytics? _analytics;
  static SharedPreferences? _prefs;
  static bool _initialized = false;

  /// Lista de eventos guardados localmente (fallback sin red/Firebase).
  static const String _keyEvents = 'analytics_events_local';

  /// Inicializa Firebase Analytics. Se llama una vez al arrancar la app.
  /// Nunca lanza: si Firebase no está listo, se queda en modo local.
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (error) {
      debugPrint('Analytics: SharedPreferences no disponible: $error');
    }

    if (Firebase.apps.isNotEmpty) {
      try {
        _analytics = FirebaseAnalytics.instance;
        await _analytics!.setAnalyticsCollectionEnabled(true);
        debugPrint('Analytics: Firebase Analytics inicializado.');
      } catch (error) {
        debugPrint('Analytics: Firebase Analytics no disponible: $error');
        _analytics = null;
      }
    } else {
      debugPrint(
        'Analytics: Firebase no inicializado. Modo solo local (SharedPreferences).',
      );
    }
  }

  /// Registra un evento genérico con parámetros opcionales.
  ///
  /// [name] es el nombre del evento (ej. 'login', 'steps_saved').
  /// [parameters] son pares clave-valor adicionales (ej. {'steps': 5000}).
  static Future<void> logEvent(
    String name, {
    Map<String, dynamic>? parameters,
  }) async {
    // Envío a Firebase Analytics si está disponible.
    if (_analytics != null) {
      try {
        await _analytics!.logEvent(
          name: name,
          parameters: parameters,
        );
      } catch (error) {
        debugPrint('Analytics: error enviando a Firebase: $error');
      }
    }

    // Copia local de respaldo.
    await _saveLocalEvent(name, parameters);
  }

  /// Evento: inicio de sesión exitoso.
  static Future<void> logLogin({String? method}) async {
    await logEvent(
      'login',
      parameters: {
        if (method != null) 'method': method,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: registro de nueva cuenta.
  static Future<void> logRegister({String? method}) async {
    await logEvent(
      'register',
      parameters: {
        if (method != null) 'method': method,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: pasos guardados del día.
  static Future<void> logStepsSaved({
    required int steps,
    required int dailyGoal,
  }) async {
    await logEvent(
      'steps_saved',
      parameters: {
        'steps': steps,
        'daily_goal': dailyGoal,
        'progress_percent': dailyGoal > 0
            ? ((steps / dailyGoal) * 100).round()
            : 0,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: agua añadida.
  static Future<void> logWaterAdded({
    required double liters,
    required double totalToday,
  }) async {
    await logEvent(
      'water_added',
      parameters: {
        'liters': liters,
        'total_today_liters': totalToday,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: sueño registrado.
  static Future<void> logSleepLogged({
    required double hoursSlept,
    required String quality,
  }) async {
    await logEvent(
      'sleep_logged',
      parameters: {
        'hours_slept': hoursSlept,
        'quality': quality,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: recordatorio activado/desactivado.
  static Future<void> logReminderEnabled({
    required int id,
    required bool enabled,
    required String time,
  }) async {
    await logEvent(
      'reminder_enabled',
      parameters: {
        'reminder_id': id,
        'enabled': enabled,
        'time': time,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: verificación de actualizaciones.
  static Future<void> logUpdateChecked({
    required bool updateAvailable,
    required String currentVersion,
    String? latestVersion,
  }) async {
    await logEvent(
      'update_checked',
      parameters: {
        'update_available': updateAvailable,
        'current_version': currentVersion,
        if (latestVersion != null) 'latest_version': latestVersion,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: perfil actualizado.
  static Future<void> logProfileUpdated({
    required List<String> fields,
  }) async {
    await logEvent(
      'profile_updated',
      parameters: {
        'fields': fields.join(','),
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: meta configurada (diaria, semanal o mensual).
  static Future<void> logGoalUpdated({
    required String type,
    required int value,
  }) async {
    await logEvent(
      'goal_updated',
      parameters: {
        'goal_type': type,
        'value': value,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Evento: pantalla vista (screen view).
  static Future<void> logScreenView({
    required String screenName,
  }) async {
    await logEvent(
      'screen_view',
      parameters: {
        'screen_name': screenName,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Guarda el evento en SharedPreferences como respaldo local.
  static Future<void> _saveLocalEvent(
    String name,
    Map<String, dynamic>? parameters,
  ) async {
    if (_prefs == null) return;
    try {
      final raw = _prefs!.getString(_keyEvents);
      final List<Map<String, dynamic>> events = [];
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw) as List<dynamic>;
          events.addAll(
            decoded.whereType<Map<dynamic, dynamic>>().map(
              (item) => Map<String, dynamic>.from(item),
            ),
          );
        } catch (_) {
          // Si el JSON local está corrupto, empezamos de cero.
        }
      }
      events.add({
        'name': name,
        'parameters': parameters,
        'timestamp': DateTime.now().toIso8601String(),
      });
      // Mantener solo los últimos 200 eventos locales.
      if (events.length > 200) {
        events.removeRange(0, events.length - 200);
      }
      await _prefs!.setString(_keyEvents, jsonEncode(events));
    } catch (error) {
      debugPrint('Analytics: no se pudo guardar evento local: $error');
    }
  }

  /// Lee los eventos guardados localmente (útil para depuración sin red).
  static Future<List<Map<String, dynamic>>> getLocalEvents() async {
    if (_prefs == null) return [];
    final raw = _prefs!.getString(_keyEvents);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Borra los eventos guardados localmente.
  static Future<void> clearLocalEvents() async {
    if (_prefs == null) return;
    await _prefs!.remove(_keyEvents);
  }
}