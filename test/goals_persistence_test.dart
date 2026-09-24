import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vitals/core/app_config.dart';
import 'package:vitals/models/user_profile.dart';
import 'package:vitals/services/firebase_profile_service.dart';
import 'package:vitals/services/metrics_service.dart';
import 'package:vitals/services/session_store.dart';

/// Pruebas de regresión del error "la meta se revierte".
///
/// Al guardar una meta nueva debe quedar en la copia local, y una instantánea
/// antigua del perfil (la que usan las pantallas que se construyeron antes del
/// cambio) no debe devolver la meta a su valor por defecto.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const uid = 'usuario-de-prueba';

  UserProfile profileWith({
    String owner = uid,
    int? dailyGoal,
    int? weeklyGoal,
    int? monthlyGoal,
  }) {
    return UserProfile(
      uid: owner,
      nombre: 'Ana',
      apellidoPaterno: 'Pérez',
      apellidoMaterno: 'Gómez',
      edad: 30,
      peso: 60,
      estatura: 165,
      alergias: '',
      enfermedadesCronicas: '',
      accelPermission: true,
      pedometerPermission: true,
      condicionCronica: 'Ninguna',
      dailyGoal: dailyGoal ?? AppConfig.defaultDailyGoal,
      weeklyGoal: weeklyGoal ?? AppConfig.defaultWeeklyGoal,
      monthlyGoal: monthlyGoal ?? AppConfig.defaultMonthlyGoal,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await MetricsService.instance.resetAll();
  });

  test('la meta guardada se conserva en el dispositivo', () async {
    final metrics = MetricsService.instance;
    metrics.profile = profileWith();

    final savedOk = await metrics.updateGoals(
      dailyGoal: 12345,
      weeklyGoal: 70000,
      monthlyGoal: 300000,
    );

    expect(savedOk, isTrue);
    final stored = await SessionStore.loadProfile();
    expect(stored, isNotNull);
    expect(stored!.dailyGoal, 12345);
    expect(stored.weeklyGoal, 70000);
    expect(stored.monthlyGoal, 300000);
  });

  test('una instantánea antigua del perfil no revierte la meta', () async {
    final metrics = MetricsService.instance;
    metrics.profile = profileWith();
    await metrics.updateGoals(dailyGoal: 12345);

    // Copia creada antes del cambio (con las metas por defecto) que llega
    // desde el guardado de la foto de perfil o al restaurar la sesión.
    await metrics.load(profileWith());

    expect(metrics.profile.dailyGoal, 12345);
  });

  test('updateGoals nunca lanza excepcion visible', () async {
    final metrics = MetricsService.instance;
    metrics.profile = profileWith();

    // Debe completarse sin lanzar, aunque la nube no esté disponible
    // (en pruebas Firebase no está inicializado).
    final savedOk = await metrics.updateGoals(dailyGoal: 9999);

    expect(savedOk, isTrue);
    expect(metrics.profile.dailyGoal, 9999);
    final stored = await SessionStore.loadProfile();
    expect(stored, isNotNull);
    expect(stored!.dailyGoal, 9999);
  });

  test('el perfil de otra cuenta sí reemplaza las metas', () async {
    final metrics = MetricsService.instance;
    metrics.profile = profileWith();
    await metrics.updateGoals(dailyGoal: 12345);

    await metrics.load(profileWith(owner: 'otra-cuenta'));

    expect(metrics.profile.dailyGoal, AppConfig.defaultDailyGoal);
  });

  test('volver a registrar la misma cuenta conserva las metas', () async {
    // La cuenta ya tenía metas propias guardadas en este dispositivo.
    await SessionStore.saveProfile(profileWith(dailyGoal: 12345));

    // El formulario de registro reconstruye el perfil con valores por defecto.
    final saved = await FirebaseProfileService.instance.save(profileWith());

    expect(saved.dailyGoal, 12345);
    final stored = await SessionStore.loadProfile();
    expect(stored, isNotNull);
    expect(stored!.dailyGoal, 12345);
  });
}
