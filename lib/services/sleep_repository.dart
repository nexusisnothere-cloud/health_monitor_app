import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../core/sleep_performance.dart';
import '../firebase_service.dart';
import '../sleep_service.dart';
import 'sensor_calibration.dart';
import 'session_store.dart';

/// Síntomas y consejos según las horas dormidas.
class SleepSymptoms {
  final double hoursSlept;
  final String headline;
  final String explanation;
  final List<String> symptoms;
  final List<String> recommendations;

  const SleepSymptoms({
    required this.hoursSlept,
    required this.headline,
    required this.explanation,
    required this.symptoms,
    required this.recommendations,
  });

  /// Rendimiento del descanso calculado con las horas dormidas:
  /// Excelente (7-9 h), Bueno (6-7 h), Regular (5-6 h) o Bajo (<5 h).
  SleepPerformance get performance =>
      evaluateSleepPerformance(hoursSlept);

  /// Clasifica el descanso con la misma escala que [evaluateSleepPerformance]
  /// (Excelente, Bueno, Regular o Bajo) y explica los síntomas asociados.
  factory SleepSymptoms.from(SleepLog log) {
    final hours = log.totalHours;
    final performance = evaluateSleepPerformance(hours);

    // Dormir más de 9 horas también desregula el descanso: usa la narrativa
    // de exceso de sueño, sea cual sea el nivel calculado.
    if (hours > 9) {
      return SleepSymptoms(
        hoursSlept: hours,
        headline: 'Dormiste de más',
        explanation:
            'Más de 9 horas puede dejarte aturdido. Revisa si hay siestas '
            'largas o un horario irregular.',
        symptoms: const [
          'Pesadez al despertar.',
          'Niebla mental durante la mañana.',
        ],
        recommendations: const [
          'Mantén un despertar a la misma hora.',
          'Limita las siestas a 20 minutos antes de las 4 p.m.',
        ],
      );
    }

    return switch (performance) {
      SleepPerformance.excellent => SleepSymptoms(
        hoursSlept: hours,
        headline: 'Dormiste bien',
        explanation: 'Entre 7 y 9 horas es el rango recomendado para adultos.',
        symptoms: const [
          'Memoria y concentración en buen nivel.',
          'Menor riesgo de irritabilidad y ansiedad.',
          'Mejor control del apetito y de la glucosa.',
        ],
        recommendations: const [
          'Mantén el mismo horario los fines de semana.',
          'Exponte a luz natural durante la mañana.',
        ],
      ),
      SleepPerformance.good => SleepSymptoms(
        hoursSlept: hours,
        headline: 'Dormiste casi bien',
        explanation: 'Entre 6 y 7 horas: cerca del rango recomendado (7-9 h).',
        symptoms: const [
          'Somnolencia leve a media tarde.',
          'Atención algo dispersa en tareas largas.',
          'Más antojos de comida calórica.',
        ],
        recommendations: const [
          'Adelanta 15-30 minutos la hora de acostarte.',
          'Evita cafeína después de las 4 de la tarde.',
        ],
      ),
      SleepPerformance.fair => SleepSymptoms(
        hoursSlept: hours,
        headline: 'Dormiste a medias',
        explanation: 'Entre 5 y 6 horas: descanso parcial, con deuda de sueño.',
        symptoms: const [
          'Somnolencia a media tarde.',
          'Dificultad para mantener la atención.',
          'Más antojos de comida calórica.',
        ],
        recommendations: const [
          'Adelanta 30 minutos la hora de acostarte.',
          'Evita cafeína después de las 4 de la tarde.',
          'Deja las pantallas 1 hora antes de dormir.',
        ],
      ),
      SleepPerformance.poor => SleepSymptoms(
        hoursSlept: hours,
        headline: 'Dormiste mal',
        explanation:
            'Menos de 5 horas: la deuda de sueño ya afecta tu salud diaria.',
        symptoms: const [
          'Fatiga y dolores de cabeza.',
          'Irritabilidad y bajo estado de ánimo.',
          'Presión arterial y glucosa más inestables.',
          'Sistema inmune más vulnerable a infecciones.',
        ],
        recommendations: const [
          'Acuéstate y levántate siempre a la misma hora.',
          'Cena ligero al menos 2 horas antes de dormir.',
          'Habitación fresca (18-20 °C), oscura y en silencio.',
          'Si persiste más de 3 semanas, consulta a tu profesional de salud.',
        ],
      ),
    };
  }
}

/// Historial de sueño local + nube. Las cuentas nuevas empiezan en cero:
/// no se inyectan registros de demostración.
class SleepRepository extends ChangeNotifier {
  SleepRepository._();

  static final SleepRepository instance = SleepRepository._();

  List<SleepLog> logs = const [];
  SensorCalibration calibration = SensorCalibration.defaults;
  bool isLoaded = false;

  SleepLog? get lastNight => logs.isEmpty ? null : logs.first;

  SleepSymptoms? get symptoms {
    final night = lastNight;
    if (night == null) return null;
    return SleepSymptoms.from(night);
  }

  Future<void> load() async {
    final raw = await SessionStore.loadList(AppConfig.keySleepLogsJson);
    logs = raw.map(_fromLocal).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    calibration = await SleepSensorCalibrator.restore();
    isLoaded = true;
    notifyListeners();
  }

  Future<void> save(SleepLog log) async {
    logs = [log, ...logs.where((item) => item.date != log.date)];
    await _persist();
    notifyListeners();
    try {
      await SleepService.addSleepLog(log);
    } catch (error) {
      debugPrint('Sueño: no se pudo copiar a Firestore: $error');
    }
  }

  Future<void> calibrate() async {
    calibration = await SleepSensorCalibrator.run();
    notifyListeners();
  }

  Future<void> _persist() async {
    await SessionStore.saveList(
      AppConfig.keySleepLogsJson,
      logs.map(_toLocal).toList(),
    );
  }

  Map<String, dynamic> _toLocal(SleepLog log) => {
    'id': log.id,
    'date': log.date.toIso8601String(),
    'bedTime': log.bedTime.toIso8601String(),
    'wakeTime': log.wakeTime.toIso8601String(),
    'deepMinutes': log.deepMinutes,
    'lightMinutes': log.lightMinutes,
    'remMinutes': log.remMinutes,
    'awakeMinutes': log.awakeMinutes,
    'notes': log.notes,
    'quality': log.quality.name,
  };

  SleepLog _fromLocal(Map<String, dynamic> map) {
    DateTime parse(String key, DateTime fallback) {
      final raw = map[key] as String?;
      return DateTime.tryParse(raw ?? '') ?? fallback;
    }

    final date = parse('date', DateTime.now());
    final qualityName = map['quality'] as String? ?? 'bueno';
    return SleepLog(
      id: map['id'] as String? ?? '',
      date: date,
      bedTime: parse('bedTime', date.subtract(const Duration(hours: 8))),
      wakeTime: parse('wakeTime', date),
      deepMinutes: (map['deepMinutes'] as num?)?.toInt() ?? 0,
      lightMinutes: (map['lightMinutes'] as num?)?.toInt() ?? 0,
      remMinutes: (map['remMinutes'] as num?)?.toInt() ?? 0,
      awakeMinutes: (map['awakeMinutes'] as num?)?.toInt() ?? 0,
      notes: map['notes'] as String? ?? '',
      quality: SleepQuality.values.firstWhere(
        (item) => item.name == qualityName,
        orElse: () => SleepQuality.bueno,
      ),
    );
  }
}

/// Evita un warning de unused import si Firebase no está listo.
bool get sleepCloudAvailable => FirebaseService.isReady;
