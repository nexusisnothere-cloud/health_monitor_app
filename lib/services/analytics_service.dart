import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_service.dart';

/// Servicio de analítica de la app VITALS.
///
/// Envía eventos a:
/// 1. Firebase Analytics (panel de Google Analytics de Firebase).
/// 2. Firestore, colección `analytics_events` (uno por documento).
/// 3. SharedPreferences como respaldo local si Firestore falla o no hay red.
class AnalyticsService {
  AnalyticsService._();

  static final AnalyticsService instance = AnalyticsService._();

  static FirebaseAnalytics? _analytics;
  static FirebaseFirestore? _firestore;
  static SharedPreferences? _prefs;
  static bool _initialized = false;

  /// Clave para los eventos guardados localmente (respaldo sin red).
  static const String _keyEvents = 'analytics_events_local';

  /// Inicializa Firebase Analytics y Firestore. Se llama una vez al arrancar.
  /// Nunca lanza: si falta algo, se queda en modo local.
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

      try {
        _firestore = FirebaseFirestore.instance;
        debugPrint('Analytics: Firestore inicializado.');
      } catch (error) {
        debugPrint('Analytics: Firestore no disponible: $error');
        _firestore = null;
      }
    } else {
      debugPrint(
        'Analytics: Firebase no inicializado. Modo solo local.',
      );
    }
  }

  /// UID del usuario logueado (vacío si no hay sesión).
  static String? get _uid => FirebaseService.currentUser?.uid;

  /// Registra un evento genérico con parámetros opcionales.
  ///
  /// [name] es el nombre del evento (ej. 'login', 'steps_saved').
  /// [parameters] son pares clave-valor adicionales.
  static Future<void> logEvent(
    String name, {
    Map<String, dynamic>? parameters,
  }) async {
    final params = Map<String, dynamic>.from(parameters ?? {});
    params['timestamp'] = DateTime.now().toIso8601String();
    if (_uid != null) params['user_id'] = _uid!;

    // 1. Firebase Analytics (panel de Google).
    if (_analytics != null) {
      try {
        await _analytics!.logEvent(name: name, parameters: params);
      } catch (error) {
        debugPrint('Analytics: error enviando a Firebase Analytics: $error');
      }
    }

    // 2. Firestore (colección analytics_events, un documento por evento).
    if (_firestore != null) {
      try {
        await _firestore!
            .collection('analytics_events')
            .add({
              'name': name,
              'parameters': params,
              'timestamp': FieldValue.serverTimestamp(),
              'user_id': _uid,
            });
        debugPrint('Analytics: evento guardado en Firestore ($name).');
      } catch (error) {
        debugPrint('Analytics: error guardando en Firestore: $error');
        // Fallback a local si Firestore falla.
        await _saveLocalEvent(name, params);
      }
    } else {
      await _saveLocalEvent(name, params);
    }
  }

  /// Evento: inicio de sesión exitoso.
  static Future<void> logLogin({String? method}) async {
    await logEvent(
      'login',
      parameters: {
        if (method != null) 'method': method,
      },
    );
  }

  /// Evento: registro de nueva cuenta.
  static Future<void> logRegister({String? method}) async {
    await logEvent(
      'register',
      parameters: {
        if (method != null) 'method': method,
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
      },
    );
  }

  /// Guarda el evento en SharedPreferences como respaldo local.
  static Future<void> _saveLocalEvent(
    String name,
    Map<String, dynamic> parameters,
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
          // JSON corrupto: empezamos de cero.
        }
      }
      events.add(Map<String, dynamic>.from(parameters)..
        addAll({'name': name, 'saved_locally': true}));
      if (events.length > 200) {
        events.removeRange(0, events.length - 200);
      }
      await _prefs!.setString(_keyEvents, jsonEncode(events));
    } catch (error) {
      debugPrint('Analytics: no se pudo guardar evento local: $error');
    }
  }

  /// Lee los eventos guardados localmente (útil para depurar sin red).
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