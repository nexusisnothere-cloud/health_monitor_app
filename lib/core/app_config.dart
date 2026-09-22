/// Configuración global de la aplicación.
class AppConfig {
  AppConfig._();

  /// Única cuenta con rol de administrador.
  static const String adminEmail = 'vcponcezapata@gmail.com';

  /// Edad a partir de la cual se aplican los cuidados de adulto mayor.
  static const int seniorAge = 50;

  /// Metas por defecto para una cuenta nueva (nunca datos de ejemplo).
  static const int defaultDailyGoal = 8000;
  static const int defaultWeeklyGoal = 56000;
  static const int defaultMonthlyGoal = 240000;

  static const double defaultWaterGoalLiters = 2.0;
  static const int defaultSleepGoalMinutes = 480;

  /// Claves de SharedPreferences para la sesión persistente.
  static const String keyRegistered = 'is_registered';
  static const String keyProfileJson = 'profile_json';
  static const String keySessionId = 'sessionId';
  static const String keySettingsJson = 'settings_json';
  static const String keyTodayJson = 'today_metrics_json';
  static const String keyHistoryJson = 'history_metrics_json';
  static const String keySleepLogsJson = 'sleep_logs_json';
  static const String keyCycleLogsJson = 'cycle_logs_json';
  static const String keySensorCalibrationJson = 'sensor_calibration_json';
  static const String keyPermissionAsked = 'permission_asked';
  static const String keyAutoSleepJson = 'auto_sleep_state_json';

  /// Copia de la última cuenta autenticada en este dispositivo. No se borra
  /// al cerrar sesión: es la que permite volver a entrar con la huella
  /// dactilar o rellenar el acceso a la cuenta ya registrada.
  static const String keyLastAccountJson = 'last_account_json';
}
