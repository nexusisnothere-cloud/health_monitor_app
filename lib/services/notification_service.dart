import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Notificaciones locales del sistema (canal nativo de Android).
/// Se usan para el mensaje de enhorabuena cuando se cumple la meta diaria,
/// semanal o mensual fuera de la app.
class NotificationService {
  NotificationService._();

  static const MethodChannel _channel = MethodChannel(
    'health_monitor_app/notifications',
  );

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  /// Pide el permiso POST_NOTIFICATIONS al administrador de Android.
  static Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      final granted =
          await _channel.invokeMethod<bool>('requestNotificationPermission') ??
          false;
      return granted;
    } catch (error) {
      debugPrint('Notificaciones: no se pudo pedir permiso: $error');
      return false;
    }
  }

  /// Muestra la felicitación por haber cumplido la meta.
  static Future<void> showCongratulations({
    required String title,
    required String body,
    String channelName = 'Metas cumplidas',
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('showNotification', {
        'title': title,
        'body': body,
        'channelName': channelName,
      });
    } catch (error) {
      debugPrint('Notificaciones: no se pudo mostrar la felicitación: $error');
    }
  }

  /// Muestra el aviso de que hay una version nueva publicada.
  static Future<void> showUpdateAvailable({
    required String version,
    required String body,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('showUpdateNotification', {
        'version': version,
        'body': body,
      });
    } catch (error) {
      debugPrint('Notificaciones: no se pudo avisar de la version: $error');
    }
  }

  /// Programa un recordatorio diario a las [hour]:[minute] (hora local del
  /// teléfono, p. ej. CDMX). El mismo [id] reprograma el mismo aviso.
  /// Devuelve false si Android no tiene el permiso de notificaciones.
  static Future<bool> scheduleDailyReminder({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    if (!isSupported) return false;
    try {
      await _channel.invokeMethod<void>('scheduleDailyReminder', {
        'id': id,
        'hour': hour,
        'minute': minute,
        'title': title,
        'body': body,
      });
      return true;
    } catch (error) {
      debugPrint(
        'Notificaciones: no se pudo programar el recordatorio: $error',
      );
      return false;
    }
  }

  /// Cancela el recordatorio con ese [id].
  static Future<void> cancelDailyReminder(int id) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('cancelDailyReminder', {'id': id});
    } catch (error) {
      debugPrint('Notificaciones: no se pudo cancelar: $error');
    }
  }

  /// Mensaje de enhorabuena según el periodo alcanzado.
  static String congratulationsBody({
    required String period,
    required int steps,
    required int goal,
  }) {
    return '¡Enhorabuena! Cumpliste tu meta $period: '
        '$steps de $goal pasos. Sigue así, cada paso cuenta para tu salud.';
  }
}
