import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vitals/core/app_config.dart';
import 'package:vitals/core/app_colors.dart';
import 'package:vitals/models/daily_metrics.dart';
import 'package:vitals/models/user_profile.dart';
import 'package:vitals/services/health_coach_service.dart';
import 'package:vitals/services/metrics_service.dart';
import 'package:vitals/services/reminder_service.dart';
import 'package:vitals/services/session_store.dart';
import 'package:vitals/state/settings_scope.dart';
import 'package:vitals/widgets/glass_mode_switch.dart';
import 'package:vitals/widgets/glass_surface.dart';

/// Monta [child] dentro de un SettingsScope con el modo glass pedido.
Widget _host(Widget child, {required bool glass}) {
  return SettingsScope(
    themeMode: ThemeMode.light,
    seedColor: AppColors.seed,
    amoled: false,
    useSystemColor: false,
    glassMode: glass,
    onThemeModeChanged: (_) {},
    onSeedColorChanged: (_) {},
    onAmoledChanged: (_) {},
    onUseSystemColorChanged: (_) {},
    onGlassModeChanged: (_) {},
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

/// Tarjeta de ejemplo para comprobar el estilo de superficie.
class _SampleCard extends StatelessWidget {
  const _SampleCard();

  @override
  Widget build(BuildContext context) {
    return const SurfaceCard(child: Text('Tarjeta de prueba'));
  }
}

/// Pruebas de la v9: corte de día a medianoche local, copia de metas por
/// cuenta, paleta extendida, recordatorios y coach de salud.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  UserProfile profileWith({
    String owner = 'v9-test',
    int? dailyGoal,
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
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await MetricsService.instance.resetAll();
  });

  group('Corte de día a medianoche local', () {
    test('ensureFreshDay abre el día nuevo si el calendario local cambió', () async {
      final metrics = MetricsService.instance;
      await metrics.load(profileWith());

      // Simula que la app quedó con el día de ayer todavía en memoria.
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      metrics.today = DailyMetrics.empty(yesterday).copyWith(
        steps: 9000,
        waterLiters: 2,
        activeMinutes: 60,
      );

      await metrics.ensureFreshDay();

      expect(metrics.today.date, DailyMetrics.dayOnly(DateTime.now()));
      expect(metrics.today.steps, 0);
      expect(metrics.today.waterLiters, 0);
      expect(metrics.today.activeMinutes, 0);
    });

    test('no toca nada si todavía es el mismo día', () async {
      final metrics = MetricsService.instance;
      await metrics.load(profileWith());
      metrics.today = metrics.today.copyWith(steps: 1234);

      await metrics.ensureFreshDay();

      expect(metrics.today.steps, 1234);
    });

    test('DailyMetrics.dayOnly descarta la hora', () {
      final now = DateTime.now();
      expect(
        DailyMetrics.dayOnly(now),
        DateTime(now.year, now.month, now.day),
      );
    });
  });

  group('Metas por cuenta', () {
    test('las metas sobreviven a un perfil con valores por defecto', () async {
      final metrics = MetricsService.instance;
      await metrics.load(profileWith());
      await metrics.updateGoals(dailyGoal: 15000, weeklyGoal: 90000);

      await metrics.load(profileWith());

      expect(metrics.profile.dailyGoal, 15000);
      expect(metrics.profile.weeklyGoal, 90000);
    });
  });

  group('Paleta extendida', () {
    test('todos los colores tienen nombre legible', () {
      for (final color in AppColors.seedChoices) {
        expect(AppColors.nameOf(color), isNot('Color personalizado'));
      }
    });

    test('un color libre sigue teniendo nombre genérico', () {
      expect(
        AppColors.nameOf(const Color(0xFF123456)),
        'Color personalizado',
      );
    });

    test('el modo Liquid Glass se guarda y se restaura', () {
      final settings = AppSettings.defaults.copyWith(glassMode: true);
      expect(AppSettings.fromMap(settings.toMap()).glassMode, isTrue);
    });
  });

  group('Estilo de interfaz: Expressive <-> Liquid Glass', () {
    testWidgets('apagado, SurfaceCard queda sólida y sin desenfoque', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const _SampleCard(), glass: false));

      expect(find.byType(SurfaceCard), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('encendido, SurfaceCard añade el desenfoque', (tester) async {
      await tester.pumpWidget(_host(const _SampleCard(), glass: true));

      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('el fondo glass no invade el margen de la tarjeta', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const SurfaceCard(
            margin: EdgeInsets.only(bottom: 24),
            padding: EdgeInsets.all(16),
            child: SizedBox(height: 50, child: Text('Tarjeta')),
          ),
          glass: true,
        ),
      );

      // El fondo translúcido (DecoratedBox con gradiente) debe medir solo la
      // tarjeta: 50 de contenido + 32 de padding, nunca + 24 del margen.
      final background = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).gradient != null,
      );
      expect(background, findsOneWidget);
      expect(tester.getSize(background).height, 82);
    });

    testWidgets('el interruptor de Ajustes refleja el modo activo', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const GlassModeSwitch(), glass: true));

      expect(find.text('Estilo Liquid Glass'), findsOneWidget);
      expect(find.textContaining('Liquid Glass (translúcido)'), findsOneWidget);
    });

    testWidgets('apagado, el interruptor indica Material 3 Expressive', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const GlassModeSwitch(), glass: false));

      expect(find.textContaining('Material 3 Expressive'), findsOneWidget);
    });

    testWidgets('el interruptor avisa al tocarlo y cambia el estilo', (
      tester,
    ) async {
      bool? requested;
      await tester.pumpWidget(
        SettingsScope(
          themeMode: ThemeMode.light,
          seedColor: AppColors.seed,
          amoled: false,
          useSystemColor: false,
          glassMode: false,
          onThemeModeChanged: (_) {},
          onSeedColorChanged: (_) {},
          onAmoledChanged: (_) {},
          onUseSystemColorChanged: (_) {},
          onGlassModeChanged: (value) => requested = value,
          child: const MaterialApp(
            home: Scaffold(body: GlassModeSwitch()),
          ),
        ),
      );

      await tester.tap(find.byType(Switch));
      await tester.pump();

      expect(requested, isTrue);
    });
  });

  group('Recordatorios', () {
    test('los valores de fábrica traen hora y activados', () {
      expect(ReminderService.defaults, hasLength(3));
      for (final config in ReminderService.defaults) {
        expect(config.enabled, isTrue);
        expect(config.timeLabel, matches(r'^\d{2}:\d{2}$'));
      }
    });

    test('la configuración guardada sustituye a la de fábrica', () async {
      // Se escribe con la misma API que usa la app (no con setMockInitialValues,
      // que no reemplaza la instancia cacheada de SharedPreferences).
      await SessionStore.saveBool(
        'reminder_enabled_${ReminderService.idWaterMorning}',
        false,
      );
      await SessionStore.saveInt(
        'reminder_minutes_${ReminderService.idWaterMorning}',
        7 * 60 + 30,
      );

      final configs = await ReminderService.load();
      final morning = configs.firstWhere(
        (item) => item.id == ReminderService.idWaterMorning,
      );

      expect(morning.enabled, isFalse);
      expect(morning.hour, 7);
      expect(morning.minute, 30);
    });
  });

  group('Coach de salud', () {
    DailyMetrics day({int steps = 0, double water = 0}) =>
        DailyMetrics.empty(DateTime.now()).copyWith(
          steps: steps,
          waterLiters: water,
        );

    test('avisa cuando dormiste poco', () {
      final tip = HealthCoachService.localTip(
        today: day(steps: 5000),
        dailyGoal: 10000,
        waterGoalLiters: 2.0,
        sleepHours: 4.5,
      );
      expect(tip, contains('4.5'));
    });

    test('celebra la meta cumplida', () {
      final tip = HealthCoachService.localTip(
        today: day(steps: 12000, water: 2),
        dailyGoal: 10000,
        waterGoalLiters: 2.0,
      );
      expect(tip, contains('Cumpliste'));
    });

    test('invita a caminar cuando no hay pasos', () {
      final tip = HealthCoachService.localTip(
        today: day(),
        dailyGoal: 10000,
        waterGoalLiters: 2.0,
      );
      expect(tip, contains('caminata'));
    });

    test('sin clave de IA devuelve el consejo local', () async {
      final answer = await HealthCoachService.tipOfTheDay(
        today: day(steps: 12000),
        dailyGoal: 10000,
        waterGoalLiters: 2.0,
      );
      expect(answer.fromAi, isFalse);
      expect(answer.text, isNotEmpty);
    });
  });
}
