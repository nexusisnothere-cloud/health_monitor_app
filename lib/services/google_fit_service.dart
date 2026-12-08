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

class GoogleFitService {
  GoogleFitService._();

  static final GoogleFitService instance = GoogleFitService._();

  final Health _health = Health();

  Future<void> configure() async {
    await _health.configure();
  }

  Future<bool> isAvailable() async {
    await configure();
    if (Platform.isAndroid) {
      final status = await _health.getHealthConnectSdkStatus();
      return status == HealthConnectSdkStatus.sdkAvailable;
    }
    return Platform.isIOS;
  }

  Future<void> installHealthConnect() async {
    await configure();
    if (Platform.isAndroid) {
      await _health.installHealthConnect();
    }
  }

  Future<bool> requestPermissions() async {
    await configure();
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

      final value = _extractNumericValue(point);
      final updated = _mergeByType(existing, point.type, value);
      byDay[dayKey] = updated;
    }

    return byDay.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  double _extractNumericValue(HealthDataPoint point) {
    final value = point.value;
    if (value is NumericHealthValue) {
      return value.numericValue.toDouble();
    }
    return 0.0;
  }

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

  SleepPerformance sleepPerformanceFor(double totalSleepHours) =>
      evaluateSleepPerformance(totalSleepHours);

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
      await HealthDataService.addSample(sample);
    }
  }
}