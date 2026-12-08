import 'package:firebase_data_connect/firebase_data_connect.dart' as dc;
import 'package:flutter/foundation.dart';

import '../dataconnect_generated/generated.dart';
import '../firebase_service.dart';
import '../models/daily_metrics.dart';
import '../models/user_profile.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  Future<bool> upsertProfile(UserProfile profile) async {
    if (!FirebaseService.isReady) return false;
    try {
      await ExampleConnector.instance
          .upsertMyHealthProfile(name: profile.displayName)
          .lastName(profile.apellidoPaterno)
          .maternalLastName(profile.apellidoMaterno)
          .email(profile.email)
          .age(profile.edad)
          .gender(profile.genero)
          .condition(profile.condicionCronica)
          .allergies(profile.alergias)
          .chronicDiseases(profile.enfermedadesCronicas)
          .weightKg(profile.peso)
          .heightCm(profile.estatura)
          .profilePhotoUrl(profile.fotoPerfilUrl)
          .accelerometerAvailable(profile.accelPermission)
          .activityRecognitionGranted(profile.pedometerPermission)
          .dailyGoal(profile.dailyGoal)
          .weeklyGoal(profile.weeklyGoal)
          .monthlyGoal(profile.monthlyGoal)
          .execute();
      return true;
    } catch (error) {
      debugPrint('PostgreSQL: perfil no sincronizado: $error');
      return false;
    }
  }

  Future<bool> insertSample(DailyMetrics metrics) async {
    if (!FirebaseService.isReady) return false;
    try {
      await ExampleConnector.instance
          .addHealthSample(
            recordedAt: dc.Timestamp.fromJson(
              metrics.date.toUtc().toIso8601String(),
            ),
            steps: metrics.steps,
            calories: metrics.calories,
            waterLiters: metrics.waterLiters,
            distanceKm: metrics.distanceKm,
          )
          .execute();
      return true;
    } catch (error) {
      debugPrint('PostgreSQL: muestra no guardada: $error');
      return false;
    }
  }

  Future<List<DailyMetrics>> fetchSamples() async {
    if (!FirebaseService.isReady) return const [];
    try {
      final result = await ExampleConnector.instance
          .listMyHealthSamples()
          .execute();
      return result.data.healthSamples
          .map(
            (sample) => DailyMetrics(
              date: _dateOf(sample.recordedAt),
              steps: sample.steps,
              calories: sample.calories,
              waterLiters: sample.waterLiters,
              distanceKm: sample.distanceKm,
            ),
          )
          .toList();
    } catch (error) {
      debugPrint('PostgreSQL: no se pudo leer el historial: $error');
      return const [];
    }
  }

  Future<SeniorActivitySummary> fetchSeniorSummary() async {
    final samples = await fetchSamples();
    return SeniorActivitySummary.fromSamples(samples);
  }

  static DateTime _dateOf(dc.Timestamp stamp) {
    final parsed = DateTime.tryParse(stamp.toJson());
    return parsed?.toLocal() ?? DateTime.now();
  }
}

class SeniorActivitySummary {
  final bool available;
  final int daysAnalyzed;
  final double averageSteps;
  final double averageActiveMinutes;
  final double averageWaterLiters;

  const SeniorActivitySummary({
    required this.available,
    required this.daysAnalyzed,
    required this.averageSteps,
    required this.averageActiveMinutes,
    required this.averageWaterLiters,
  });

  factory SeniorActivitySummary.fromSamples(List<DailyMetrics> samples) {
    if (samples.isEmpty) {
      return const SeniorActivitySummary(
        available: false,
        daysAnalyzed: 0,
        averageSteps: 0,
        averageActiveMinutes: 0,
        averageWaterLiters: 0,
      );
    }
    double mean(Iterable<num> values) =>
        values.fold<double>(0, (sum, value) => sum + value) / samples.length;

    return SeniorActivitySummary(
      available: true,
      daysAnalyzed: samples.length,
      averageSteps: mean(samples.map((s) => s.steps)),
      averageActiveMinutes: mean(samples.map((s) => s.activeMinutes)),
      averageWaterLiters: mean(samples.map((s) => s.waterLiters)),
    );
  }
}