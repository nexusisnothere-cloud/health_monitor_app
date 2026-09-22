// ═══════════════════════════════════════════════════════════════════════
//  Servicio de integración con Google Fit / Apple Health
//  Usa el paquete `health` para leer pasos, calorías, sueño, distancia,
//  frecuencia cardiaca y agua de Health Connect (Android) o HealthKit (iOS).
// ═══════════════════════════════════════════════════════════════════════

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/sleep_performance.dart';
import '../firebase_service.dart';
import '../health_data_service.dart';

/// Tipos de salud que la app solicita leer.
const List<HealthDataType> _healthTypes = [
  HealthDataType.STEPS,
  HealthDataType.ACTIVE_ENERGY_BURNED,
  HealthDataType.SLEEP_SESSION,
  HealthDataType.SLEEP_DEEP,
  HealthDataType.SLEEP_LIGHT,
  HealthDataType.SLEEP_REM,
  HealthDataType.HEART_RATE,
  HealthDataType.RESTING_HEART_RATE,
  HealthDataType.DISTANCE_DELTA,
  HealthDataType.WATER,
  HealthDataType.TOTAL_CALORIES_BURNED,
];

/// Servicio singleton que conecta con Google Fit / Apple Health.
class GoogleFitService {
  GoogleFitService._();

  static final GoogleFitService instance = GoogleFitService._();

  /// Plugin de Health Connect / HealthKit.
  final Health _health = Health();

  /// Inicializa el plugin y verifica disponibilidad de Health Connect.
  Future<void> configure() async {
    await _health.configure();
  }

  /// Verifica que Health Connect esté disponible en Android (SDK >= 34).
  Future<bool> isAvailable() async {
    await configure();
    if (Platform.isAndroid) {
      final status = await _health.getHealthConnectSdkStatus();
      return status == HealthConnectSdkStatus.sdkAvailable;
    }
    // En iOS, HealthKit está disponible por defecto.
    return Platform.isIOS;
  }

  /// Abre Play Store para instalar Google Health Connect (Android < 14).
  Future<void> installHealthConnect() async {
    await configure();
    if (Platform.isAndroid) {
      await _health.installHealthConnect();
    }
  }

  /// Solicita permisos de salud y actividad física.
  Future<bool> requestPermissions() async {
    await configure();

    // Permiso de reconocimiento de actividad (necesario para pasos en Android).
    await Permission.activityRecognition.request();

    final types = _healthTypes;
    final permissions = types.map((_) => HealthDataAccess.READ).toList();

    try {
      return await _health.requestAuthorization(
        types,
        permissions: permissions,
      );
    } catch (error) {
      debugPrint('GoogleFit: error solicitando permisos: $error');
      return false;
    }
  }

  /// Lee datos de salud desde [startDate] hasta [endDate] y los devuelve
  /// como una lista de [HealthSample] agrupada por día.
  Future<List<HealthSample>> fetchHealthData({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final authorized = await _health.hasPermissions(_healthTypes) ?? false;
    if (!authorized) {
      final granted = await requestPermissions();
      if (!granted) return [];
    }

    final points = await _health.getHealthDataFromTypes(
      types: _healthTypes,
      startTime: startDate,
      endTime: endDate,
    );

    // Agrupa puntos por fecha y suma los valores.
    final byDay = <String, HealthSample>{};
    for (final point in points) {
      final date = DateTime(
        point.dateFrom.year,
        point.dateFrom.month,
        point.dateFrom.day,
      );
      final dayKey = date.toIso8601String();
      final existing =
          byDay[dayKey] ??
          HealthSample(
            date: date,
            steps: 0,
            calories: 0,
            waterLiters: 0,
            distanceKm: 0,
          );

      // Extrae el valor numérico del HealthDataPoint.
      final value = _extractNumericValue(point);
      final updated = _mergeByType(existing, point.type, value);
      byDay[dayKey] = updated;
    }

    return byDay.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Extrae el valor numérico de un [HealthDataPoint].
  double _extractNumericValue(HealthDataPoint point) {
    final value = point.value;
    if (value is NumericHealthValue) {
      return value.numericValue.toDouble();
    }
    return 0.0;
  }

  /// Une un valor al HealthSample según el tipo de salud.
  HealthSample _mergeByType(
    HealthSample sample,
    HealthDataType type,
    double value,
  ) {
    switch (type) {
      case HealthDataType.STEPS:
        return sample.copyWith(steps: sample.steps + value.toInt());
      case HealthDataType.ACTIVE_ENERGY_BURNED:
      case HealthDataType.TOTAL_CALORIES_BURNED:
        return sample.copyWith(calories: sample.calories + value);
      case HealthDataType.DISTANCE_DELTA:
        return sample.copyWith(distanceKm: sample.distanceKm + value / 1000);
      case HealthDataType.WATER:
        return sample.copyWith(waterLiters: sample.waterLiters + value);
      default:
        return sample;
    }
  }

  /// Rendimiento del descanso según las horas dormidas registradas por
  /// Google Fit / Apple Health. Usa la misma escala que el registro manual:
  /// Excelente (7-9 h), Bueno (6-7 h), Regular (5-6 h) y Bajo (<5 h).
  SleepPerformance sleepPerformanceFor(double totalSleepHours) =>
      evaluateSleepPerformance(totalSleepHours);

  /// Sincroniza datos de Google Fit con Firestore y PostgreSQL.
  Future<void> syncWithFirestore(
    String uid, {
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!FirebaseService.isReady) return;

    final samples = await fetchHealthData(
      startDate: startDate,
      endDate: endDate,
    );

    for (final sample in samples) {
      // Guarda cada muestra como HealthSample en Firestore (scoped por UID).
      await HealthDataService.addSample(sample);
    }
  }
}
