import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/app_config.dart';
import 'session_store.dart';

/// Calibración del acelerómetro para medir el sueño.
///
/// El sensor reporta la magnitud del movimiento; durante el sueño la persona
/// se mueve muy poco. La calibración registra el ruido de reposo del
/// dispositivo para distinguir "quietud" (posible sueño) de "actividad".
class SensorCalibration {
  final bool isCalibrated;
  final double stillnessThreshold;
  final double restingNoise;
  final DateTime? calibratedAt;
  final int samples;

  const SensorCalibration({
    this.isCalibrated = false,
    this.stillnessThreshold = 0.18,
    this.restingNoise = 0,
    this.calibratedAt,
    this.samples = 0,
  });

  static const SensorCalibration defaults = SensorCalibration();

  /// ¿El movimiento medido corresponde a quietud (sueño probable)?
  bool isStillEnough(double magnitude) => magnitude.abs() <= stillnessThreshold;

  Map<String, dynamic> toMap() => {
    'isCalibrated': isCalibrated,
    'stillnessThreshold': stillnessThreshold,
    'restingNoise': restingNoise,
    'calibratedAt': calibratedAt?.toIso8601String(),
    'samples': samples,
  };

  factory SensorCalibration.fromMap(Map<String, dynamic> map) {
    final rawDate = map['calibratedAt'] as String?;
    return SensorCalibration(
      isCalibrated: (map['isCalibrated'] as bool?) ?? false,
      stillnessThreshold:
          (map['stillnessThreshold'] as num?)?.toDouble() ?? 0.18,
      restingNoise: (map['restingNoise'] as num?)?.toDouble() ?? 0,
      calibratedAt: rawDate == null ? null : DateTime.tryParse(rawDate),
      samples: (map['samples'] as num?)?.toInt() ?? 0,
    );
  }

  String get description {
    if (!isCalibrated) {
      return 'Sin calibrar. Coloca el teléfono sobre la cama y toca "Calibrar" '
          'para que la app aprenda tu nivel de quietud.';
    }
    final stamp = calibratedAt;
    final when = stamp == null
        ? ''
        : '${stamp.day}/${stamp.month} ${stamp.hour.toString().padLeft(2, '0')}:'
              '${stamp.minute.toString().padLeft(2, '0')}';
    return 'Calibrado ($when) con $samples muestras. '
        'Umbral de quietud: ${stillnessThreshold.toStringAsFixed(3)}.';
  }
}

/// Toma muestras del acelerómetro y calcula el umbral de quietud.
class SleepSensorCalibrator {
  SleepSensorCalibrator._();

  static const int _targetSamples = 60;

  /// Mide durante [seconds] segundos y devuelve la calibración resultante.
  static Future<SensorCalibration> run({int seconds = 8}) async {
    final magnitudes = <double>[];
    StreamSubscription<AccelerometerEvent>? subscription;

    final completer = Completer<void>();
    subscription = accelerometerEventStream().listen(
      (event) {
        final magnitude =
            (event.x * event.x + event.y * event.y + event.z * event.z);
        magnitudes.add(magnitude);
        if (magnitudes.length >= _targetSamples) {
          if (!completer.isCompleted) completer.complete();
        }
      },
      onError: (Object error) {
        debugPrint('Calibración: sensor no disponible: $error');
        if (!completer.isCompleted) completer.complete();
      },
    );

    Timer(Duration(seconds: seconds), () {
      if (!completer.isCompleted) completer.complete();
    });

    await completer.future;
    await subscription.cancel();

    if (magnitudes.isEmpty) {
      return SensorCalibration.defaults;
    }

    // Ruido de reposo = desviación media respecto a la mediana de la muestra.
    final sorted = [...magnitudes]..sort();
    final median = sorted[sorted.length ~/ 2];
    final deviations = magnitudes.map((value) => (value - median).abs());
    final meanDeviation =
        deviations.fold<double>(0, (sum, value) => sum + value) /
        magnitudes.length;
    final threshold = (meanDeviation * 3).clamp(0.03, 0.6);

    final calibration = SensorCalibration(
      isCalibrated: true,
      stillnessThreshold: threshold,
      restingNoise: meanDeviation,
      calibratedAt: DateTime.now(),
      samples: magnitudes.length,
    );

    await SessionStore.saveMap(
      AppConfig.keySensorCalibrationJson,
      calibration.toMap(),
    );
    return calibration;
  }

  /// Recupera la última calibración guardada.
  static Future<SensorCalibration> restore() async {
    final raw = await SessionStore.loadMap(AppConfig.keySensorCalibrationJson);
    if (raw == null) return SensorCalibration.defaults;
    return SensorCalibration.fromMap(raw);
  }
}
