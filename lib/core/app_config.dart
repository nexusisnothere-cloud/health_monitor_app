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

  // ── Avisos de actualización ───────────────────────────────────────────
  // Claves de SharedPreferences del módulo de actualizaciones.

  /// Versión de la release que la persona eligió descartar ("Ahora no").
  static const String keyUpdateDismissedVersion = 'update_dismissed_version';

  /// Versión para la que ya se montré la notificación del sistema.
  static const String keyUpdateNotifiedVersion = 'update_notified_version';

  /// Marca de tiempo (epoch ms) del último chequeo: evita repetir la consulta
  /// en cada reconstrucción de la pantalla de inicio.
  static const String keyUpdateLastCheckMillis = 'update_last_check_ms';

  // ── Origen de las versiones publicadas ────────────────────────────────

  /// Propietario del repositorio en GitHub. Déjalo vacío hasta que crees el
  /// repo; mientras tanto la app usa el documento de Firestore [updatesDocId].
  static const String githubOwner = '';

  /// Nombre del repositorio en GitHub (por ejemplo `health_monitor_app`).
  static const String githubRepo = '';

  /// ¿Hay un repositorio de GitHub configurado para consultar releases?
  static bool get githubConfigured =>
      githubOwner.isNotEmpty && githubRepo.isNotEmpty;

  /// Endpoint público de la última release (no requiere token).
  static String get githubLatestReleaseUrl =>
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  /// Colección de Firestore donde el flujo de publicación deja la versión
  /// vigente, para cuando el repositorio es privado o no hay red.
  static const String updatesCollection = 'app_updates';

  /// Documento con la última versión publicada (campo `version`).
  static const String updatesDocId = 'latest';

  /// Horas mínimas entre chequeos automáticos.
  static const int updateCheckIntervalHours = 6;
}
