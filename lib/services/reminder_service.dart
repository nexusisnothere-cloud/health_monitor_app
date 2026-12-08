import 'package:material_ui/material_ui.dart';

import 'notification_service.dart';
import 'session_store.dart';

/// Configuración de los recordatorios diarios de Vitals.
///
/// Tres avisos opcionales, cada uno con su interruptor y su hora local:
///  - 11: agua de la mañana (10:00)
///  - 12: agua de la tarde (18:00)
///  - 13: revisión de metas antes de dormir (20:00)
///
/// Se guardan en SharedPreferences y se traducen a alarmas de AlarmManager
/// en el canal nativo. Al reiniciar el teléfono Android las reprograma solo.
class ReminderService {
  ReminderService._();

  static const int idWaterMorning = 11;
  static const int idWaterEvening = 12;
  static const int idGoalCheck = 13;

  static const List<ReminderConfig> defaults = [
    ReminderConfig(
      id: idWaterMorning,
      title: 'Hora de beber agua',
      body: 'Un vaso de agua ahora te ayuda a llegar a tu meta de hoy.',
      hour: 10,
      minute: 0,
    ),
    ReminderConfig(
      id: idWaterEvening,
      title: 'Segundo vaso de agua',
      body: '¿Ya registraste tu agua de la tarde? Marca el vaso en la app.',
      hour: 18,
      minute: 0,
    ),
    ReminderConfig(
      id: idGoalCheck,
      title: 'Revisa tus metas',
      body: '¿Cómo vas hoy? Te faltan pasos para cumplir tu meta de mañana.',
      hour: 20,
      minute: 0,
    ),
  ];

  /// Lee la configuración guardada (con los valores por defecto de fábrica).
  static Future<List<ReminderConfig>> load() async {
    final result = <ReminderConfig>[];
    for (final base in defaults) {
      final enabled = await SessionStore.loadBool(_keyEnabled(base.id)) ?? true;
      final minutes =
          await SessionStore.loadInt(_keyMinutes(base.id)) ??
          (base.hour * 60 + base.minute);
      result.add(
        base.copyWith(enabled: enabled, minutesFromMidnight: minutes),
      );
    }
    return result;
  }

  /// Activa o desactiva un recordatorio y lo refleja en Android.
  static Future<bool> setEnabled(int id, bool enabled) async {
    await SessionStore.saveBool(_keyEnabled(id), enabled);
    final all = await load();
    final config = all.where((item) => item.id == id).firstOrNull;
    if (config == null) return false;
    return _apply(config);
  }

  /// Cambia la hora local de un recordatorio y reprograma la alarma.
  static Future<bool> setTime(int id, TimeOfDay time) async {
    await SessionStore.saveInt(_keyMinutes(id), time.hour * 60 + time.minute);
    final all = await load();
    final config = all.where((item) => item.id == id).firstOrNull;
    if (config == null) return false;
    return _apply(config);
  }

  /// Reprograma todos los avisos según la configuración guardada. Se llama
  /// al abrir la app (una vez concedido el permiso) para que el teléfono
  /// reiniciado o la alarma perdida vuelvan a crearse.
  static Future<void> syncAll() async {
    for (final config in await load()) {
      await _apply(config);
    }
  }

  static Future<bool> _apply(ReminderConfig config) async {
    if (!config.enabled) {
      await NotificationService.cancelDailyReminder(config.id);
      return true;
    }
    // Primera vez que se enciende: se pide POST_NOTIFICATIONS (Android 13+).
    final allowed = await NotificationService.requestPermission();
    if (!allowed) return false;
    return NotificationService.scheduleDailyReminder(
      id: config.id,
      hour: config.minutesFromMidnight ~/ 60,
      minute: config.minutesFromMidnight % 60,
      title: config.title,
      body: config.body,
    );
  }

  static String _keyEnabled(int id) => 'reminder_enabled_$id';
  static String _keyMinutes(int id) => 'reminder_minutes_$id';
}

/// Un recordatorio diario configurado.
class ReminderConfig {
  const ReminderConfig({
    required this.id,
    required this.title,
    required this.body,
    required this.hour,
    required this.minute,
    this.enabled = true,
  });

  final int id;
  final String title;
  final String body;
  final int hour;
  final int minute;
  final bool enabled;

  int get minutesFromMidnight => hour * 60 + minute;

  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  ReminderConfig copyWith({
    bool? enabled,
    int? minutesFromMidnight,
  }) {
    final total = minutesFromMidnight ?? this.minutesFromMidnight;
    return ReminderConfig(
      id: id,
      title: title,
      body: body,
      hour: total ~/ 60,
      minute: total % 60,
      enabled: enabled ?? this.enabled,
    );
  }
}
