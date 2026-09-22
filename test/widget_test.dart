import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:health_monitor_app/app.dart';
import 'package:health_monitor_app/exercise_routine_service.dart';
import 'package:health_monitor_app/firebase_service.dart';
import 'package:health_monitor_app/menstrual_cycle_service.dart';
import 'package:health_monitor_app/sleep_service.dart';

void main() {
  testWidgets('home shows clean zeroed counters', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScope(
          themeMode: ThemeMode.system,
          seedColor: AppColors.seed,
          amoled: false,
          useSystemColor: true,
          onThemeModeChanged: (_) {},
          onSeedColorChanged: (_) {},
          onAmoledChanged: (_) {},
          onUseSystemColorChanged: (_) {},
          child: const HomeModule(),
        ),
      ),
    );
    await tester.pump();

    // Los contadores de pasos deben empezar en 0 (sin datos demo).
    expect(find.text('0'), findsWidgets);
    expect(find.text('Tu salud, en una mirada'), findsOneWidget);
  });

  testWidgets(
    'pill navigation switches between health sections including sleep',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
                    home: SettingsScope(
            themeMode: ThemeMode.system,
            seedColor: AppColors.seed,
            amoled: false,
            useSystemColor: true,
            onThemeModeChanged: (_) {},
            onSeedColorChanged: (_) {},
            onAmoledChanged: (_) {},
            onUseSystemColorChanged: (_) {},
            child: const HomeModule(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Tu salud, en una mirada'), findsOneWidget);
      expect(find.text('Inicio'), findsOneWidget);

      // 1. Actividad
      await tester.tap(find.byIcon(Icons.directions_run_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Tu actividad'), findsOneWidget);
      expect(find.text('Tus Metas Configuradas'), findsOneWidget);

      // 2. Sueño
      await tester.tap(find.byIcon(Icons.bedtime_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Monitor de Sueño'), findsOneWidget);
      expect(find.text('Medidores de Calidad del Sueño'), findsOneWidget);

      // 3. Salud
      await tester.tap(find.byIcon(Icons.health_and_safety_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Bienestar general'), findsOneWidget);

      // 4. Perfil
      await tester.tap(find.byIcon(Icons.person_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Tu perfil'), findsOneWidget);

      // 5. Ajustes
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Personalización'), findsOneWidget);
      expect(find.text('Color del sistema del dispositivo'), findsOneWidget);
    },
  );

  test('admin role is strictly granted to vcponcezapata@gmail.com', () {
    expect(FirebaseService.isEmailAdmin('vcponcezapata@gmail.com'), isTrue);
    expect(FirebaseService.isEmailAdmin('VCPONCEZAPATA@GMAIL.COM'), isTrue);
    expect(FirebaseService.isEmailAdmin(' vcponcezapata@gmail.com '), isTrue);
    expect(FirebaseService.isEmailAdmin('otro@gmail.com'), isFalse);
    expect(FirebaseService.isEmailAdmin(null), isFalse);

    final adminProfile = UserProfile(
      nombre: 'Admin',
      apellidoPaterno: 'Ponce',
      apellidoMaterno: 'Zapata',
      edad: 30,
      peso: 75,
      estatura: 175,
      alergias: '',
      enfermedadesCronicas: '',
      accelPermission: true,
      pedometerPermission: true,
      condicionCronica: 'Ninguna',
      email: 'vcponcezapata@gmail.com',
    );
    expect(adminProfile.isAdmin, isTrue);

    final basicProfile = UserProfile(
      nombre: 'Basico',
      apellidoPaterno: 'Perez',
      apellidoMaterno: 'Gomez',
      edad: 25,
      peso: 65,
      estatura: 170,
      alergias: '',
      enfermedadesCronicas: '',
      accelPermission: true,
      pedometerPermission: true,
      condicionCronica: 'Ninguna',
      email: 'usuario@gmail.com',
    );
    expect(basicProfile.isAdmin, isFalse);
  });

  test('gender drives differentiated interfaces flags', () {
    final woman = UserProfile(
      nombre: 'Ana',
      apellidoPaterno: 'Lopez',
      apellidoMaterno: 'Rios',
      edad: 28,
      peso: 60,
      estatura: 165,
      alergias: '',
      enfermedadesCronicas: '',
      accelPermission: true,
      pedometerPermission: true,
      condicionCronica: 'Ninguna',
      genero: 'Mujer',
    );
    expect(woman.isFemale, isTrue);
    expect(woman.isSenior, isFalse);

    final man = UserProfile(
      nombre: 'Beto',
      apellidoPaterno: 'Perez',
      apellidoMaterno: 'Gomez',
      edad: 28,
      peso: 70,
      estatura: 172,
      alergias: '',
      enfermedadesCronicas: '',
      accelPermission: true,
      pedometerPermission: true,
      condicionCronica: 'Ninguna',
      genero: 'Hombre',
    );
    expect(man.isFemale, isFalse);

    final senior = UserProfile(
      nombre: 'Carlos',
      apellidoPaterno: 'Ramirez',
      apellidoMaterno: 'Diaz',
      edad: 68,
      peso: 80,
      estatura: 170,
      alergias: '',
      enfermedadesCronicas: '',
      accelPermission: true,
      pedometerPermission: true,
      condicionCronica: 'Hipertensión',
      genero: 'Hombre',
    );
    // La regla 50+ aplica sin importar el género.
    expect(senior.isSenior, isTrue);
  });

  test('menstrual cycle prediction from logged periods', () {
    final today = DateTime(2026, 3, 20);
    final logs = [
      PeriodLog(
        id: '1',
        start: DateTime(2026, 3, 2),
        end: DateTime(2026, 3, 6),
      ),
      PeriodLog(
        id: '2',
        start: DateTime(2026, 2, 2),
        end: DateTime(2026, 2, 6),
      ),
    ];

    final stats = MenstrualCycleService.computeStats(logs, today: today);
    expect(stats.hasData, isTrue);
    // Ciclos de 28 días en promedio.
    expect(stats.averageCycleDays, closeTo(28, 2));
    expect(stats.averagePeriodDays, closeTo(5, 0.5));
    expect(stats.nextPeriodStart, isNotNull);
    expect(stats.fertileStart, isNotNull);
    expect(stats.fertileEnd, isNotNull);
    expect(stats.predictedPeriods, hasLength(3));
    expect(MenstrualCycleService.medicalDisclaimer, isNotEmpty);
    expect(MenstrualCycleService.tips, isNotEmpty);
    expect(
      MenstrualCycleService.tipsForPhase(CyclePhase.menstrual),
      isNotEmpty,
    );
  });

  test('menstrual cycle without logs returns empty stats', () {
    final stats = MenstrualCycleService.computeStats(
      const [],
      today: DateTime(2026, 3, 20),
    );
    expect(stats.hasData, isFalse);
    expect(stats.predictedPeriods, isEmpty);
  });

  test(
    'exercise routine panels adapt to age, condition, height and gender',
    () {
      final maleAdult = ExerciseRoutineService.buildPanels(
        edad: 30,
        condicionCronica: 'Ninguna',
        estaturaCm: 175,
        genero: 'Hombre',
      );
      expect(maleAdult, isNotEmpty);
      expect(maleAdult.any((panel) => panel.title.contains('Fuerza')), isTrue);

      final femaleAdult = ExerciseRoutineService.buildPanels(
        edad: 30,
        condicionCronica: 'Ninguna',
        estaturaCm: 162,
        genero: 'Mujer',
      );
      expect(
        femaleAdult.any((panel) => panel.title.contains('Tono y equilibrio')),
        isTrue,
      );

      final seniorHypertensive = ExerciseRoutineService.buildPanels(
        edad: 70,
        condicionCronica: 'Hipertensión',
        estaturaCm: 168,
        genero: 'Hombre',
      );
      expect(
        seniorHypertensive.any(
          (panel) => panel.exercises.any((e) => e.contains('Equilibrio')),
        ),
        isTrue,
      );
      expect(
        seniorHypertensive.any((panel) => panel.subtitle.contains('tensión')),
        isTrue,
      );

      expect(ExerciseRoutineService.medicalDisclaimer, isNotEmpty);
      expect(ExerciseRoutineService.seniorCareTips, hasLength(6));
    },
  );

  test('sleep quality calculation and stage breakdown', () {
    final now = DateTime.now();
    final log = SleepLog.fromHours(
      date: now,
      bedTime: DateTime(now.year, now.month, now.day - 1, 23, 0),
      wakeTime: DateTime(now.year, now.month, now.day, 7, 0),
      quality: SleepQuality.excelente,
      notes: 'Sueño reparador',
    );

    expect(log.totalHours, closeTo(7.5, 0.6));
    expect(log.deepMinutes, greaterThan(0));
    expect(log.remMinutes, greaterThan(0));
    expect(log.lightMinutes, greaterThan(0));
    expect(log.awakeMinutes, greaterThan(0));
    expect(log.score, inInclusiveRange(70, 100));
    expect(SleepService.sleepTips, isNotEmpty);
  });

  test('short sleep records never create negative sleep stages', () {
    final date = DateTime(2026, 1, 1);
    final log = SleepLog.fromHours(
      date: date,
      bedTime: date,
      wakeTime: date.add(const Duration(minutes: 5)),
      quality: SleepQuality.regular,
    );

    expect(log.awakeMinutes, 5);
    expect(log.deepMinutes, greaterThanOrEqualTo(0));
    expect(log.lightMinutes, greaterThanOrEqualTo(0));
    expect(log.remMinutes, greaterThanOrEqualTo(0));
    expect(log.totalMinutes, greaterThanOrEqualTo(0));
  });
}
