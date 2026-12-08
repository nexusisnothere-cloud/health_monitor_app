import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_service.dart';

enum SleepQuality {
  excelente(
    'Excelente',
    Color(0xFF2E7D32),
    Icons.sentiment_very_satisfied_rounded,
    'Sueño muy reparador y profundo.',
  ),
  bueno(
    'Bueno',
    Color(0xFF1565C0),
    Icons.sentiment_satisfied_alt_rounded,
    'Descanso adecuado y energía renovada.',
  ),
  regular(
    'Regular',
    Color(0xFFEF6C00),
    Icons.sentiment_neutral_rounded,
    'Sueño ligero o con despertares intermitentes.',
  ),
  malo(
    'Malo',
    Color(0xFFC62828),
    Icons.sentiment_very_dissatisfied_rounded,
    'Descanso insuficiente o de mala calidad.',
  );

  final String label;
  final Color color;
  final IconData icon;
  final String description;

  const SleepQuality(this.label, this.color, this.icon, this.description);

  static SleepQuality fromScore(int score) {
    if (score >= 85) return SleepQuality.excelente;
    if (score >= 70) return SleepQuality.bueno;
    if (score >= 50) return SleepQuality.regular;
    return SleepQuality.malo;
  }
}

class SleepLog {
  final String id;
  final DateTime date;
  final DateTime bedTime;
  final DateTime wakeTime;
  final int deepMinutes;
  final int lightMinutes;
  final int remMinutes;
  final int awakeMinutes;
  final String notes;
  final SleepQuality quality;

  const SleepLog({
    this.id = '',
    required this.date,
    required this.bedTime,
    required this.wakeTime,
    required this.deepMinutes,
    required this.lightMinutes,
    required this.remMinutes,
    required this.awakeMinutes,
    this.notes = '',
    required this.quality,
  });

  int get totalMinutes => deepMinutes + lightMinutes + remMinutes;
  double get totalHours => totalMinutes / 60.0;
  int get timeInBedMinutes => wakeTime.difference(bedTime).inMinutes.abs();

  double get efficiencyPercent {
    if (timeInBedMinutes <= 0) return 100.0;
    return ((totalMinutes / timeInBedMinutes) * 100).clamp(0.0, 100.0);
  }

  int get score {
    // 1. Duración (óptimo 7 a 9 horas = 50 pts)
    double durationPoints = 0;
    if (totalHours >= 7 && totalHours <= 9) {
      durationPoints = 50;
    } else if (totalHours >= 6 && totalHours < 7) {
      durationPoints = 40;
    } else if (totalHours > 9 && totalHours <= 10) {
      durationPoints = 42;
    } else if (totalHours >= 5 && totalHours < 6) {
      durationPoints = 28;
    } else {
      durationPoints = (totalHours * 5).clamp(5.0, 20.0);
    }

    // 2. Fases restauradoras: Profundo + REM (óptimo >= 40% = 30 pts)
    final restorativeRatio = totalMinutes > 0
        ? (deepMinutes + remMinutes) / totalMinutes
        : 0.0;
    final restorativePoints = (restorativeRatio * 60).clamp(0.0, 30.0);

    // 3. Eficiencia: poco tiempo despierto (20 pts)
    final efficiencyPoints = ((efficiencyPercent / 100) * 20).clamp(0.0, 20.0);

    return (durationPoints + restorativePoints + efficiencyPoints)
        .round()
        .clamp(0, 100);
  }

  Map<String, dynamic> toMap() => {
    'date': Timestamp.fromDate(date),
    'bedTime': Timestamp.fromDate(bedTime),
    'wakeTime': Timestamp.fromDate(wakeTime),
    'deepMinutes': deepMinutes,
    'lightMinutes': lightMinutes,
    'remMinutes': remMinutes,
    'awakeMinutes': awakeMinutes,
    'notes': notes,
    'quality': quality.name,
    'score': score,
  };

  factory SleepLog.fromMap(Map<String, dynamic> map, [String id = '']) {
    final rawDate = map['date'];
    final rawBed = map['bedTime'];
    final rawWake = map['wakeTime'];
    final date = rawDate is Timestamp ? rawDate.toDate() : DateTime.now();
    final bedTime = rawBed is Timestamp
        ? rawBed.toDate()
        : date.subtract(const Duration(hours: 8));
    final wakeTime = rawWake is Timestamp ? rawWake.toDate() : date;

    final qualityStr = map['quality'] as String? ?? 'bueno';
    final quality = SleepQuality.values.firstWhere(
      (q) => q.name == qualityStr,
      orElse: () => SleepQuality.bueno,
    );

    return SleepLog(
      id: id,
      date: date,
      bedTime: bedTime,
      wakeTime: wakeTime,
      deepMinutes: (map['deepMinutes'] as num?)?.toInt() ?? 110,
      lightMinutes: (map['lightMinutes'] as num?)?.toInt() ?? 240,
      remMinutes: (map['remMinutes'] as num?)?.toInt() ?? 90,
      awakeMinutes: (map['awakeMinutes'] as num?)?.toInt() ?? 20,
      notes: map['notes'] as String? ?? '',
      quality: quality,
    );
  }

  /// Generador conveniente estimando fases a partir de horas totales
  factory SleepLog.fromHours({
    required DateTime date,
    required DateTime bedTime,
    required DateTime wakeTime,
    required SleepQuality quality,
    String notes = '',
  }) {
    final diffMinutes = wakeTime.difference(bedTime).inMinutes.abs();
    // En registros muy cortos, el mínimo habitual de 10 minutos despierto no
    // puede superar el tiempo total en cama; de lo contrario las fases de
    // sueño quedarían negativas.
    final estimatedAwake = (diffMinutes * 0.06).round().clamp(10, 60);
    final awake = estimatedAwake > diffMinutes ? diffMinutes : estimatedAwake;
    final sleepMins = diffMinutes - awake;
    final deep = (sleepMins * 0.23).round();
    final rem = (sleepMins * 0.22).round();
    final light = sleepMins - deep - rem;

    return SleepLog(
      date: date,
      bedTime: bedTime,
      wakeTime: wakeTime,
      deepMinutes: deep,
      lightMinutes: light,
      remMinutes: rem,
      awakeMinutes: awake,
      quality: quality,
      notes: notes,
    );
  }
}

class SleepAdviceItem {
  final String title;
  final String description;
  final IconData icon;
  final String category;

  const SleepAdviceItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.category,
  });
}

class SleepService {
  SleepService._();

  static CollectionReference<Map<String, dynamic>> _collection(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('sleepLogs');
  }

  static Stream<List<SleepLog>> watchLogs(String uid) {
    return _collection(uid)
        .orderBy('date', descending: true)
        .limit(14)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => SleepLog.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  static Future<void> addSleepLog(SleepLog log) async {
    final user = FirebaseService.currentUser;
    if (user == null) return;
    await _collection(user.uid).add(log.toMap());
  }

  /// Lista de consejos basados en evidencia científica para conciliar el sueño
  static const List<SleepAdviceItem> sleepTips = [
    SleepAdviceItem(
      title: 'Regla de los 60 minutos sin pantallas',
      description: 'La luz azul de smartphones y laptops inhibe la melatonina. Apaga tus dispositivos o usa modo nocturno 1 hora antes de dormir.',
      icon: Icons.phone_android_rounded,
      category: 'Ambiente',
    ),
    SleepAdviceItem(
      title: 'Técnica de respiración 4-7-8',
      description: 'Inhala por la nariz durante 4 segundos, mantén el aire 7 segundos y exhala lentamente por la boca en 8 segundos. Reduce la frecuencia cardíaca.',
      icon: Icons.air_rounded,
      category: 'Relajación',
    ),
    SleepAdviceItem(
      title: 'Temperatura ideal de 18°C a 20°C',
      description: 'El cuerpo necesita descender su temperatura interna para entrar en sueño profundo. Una habitación fresca y ventilada es clave.',
      icon: Icons.thermostat_rounded,
      category: 'Habitación',
    ),
    SleepAdviceItem(
      title: 'Horarios de sueño constantes',
      description: 'Acostarse y despertarse a la misma hora todos los días (incluso fines de semana) sincroniza tu reloj biológico circadiano.',
      icon: Icons.alarm_rounded,
      category: 'Rutina',
    ),
    SleepAdviceItem(
      title: 'Corte de cafeína 6 horas antes',
      description: 'La cafeína bloquea los receptores de adenosina en el cerebro y tarda entre 5 y 7 horas en metabolizarse a la mitad.',
      icon: Icons.coffee_rounded,
      category: 'Alimentación',
    ),
    SleepAdviceItem(
      title: 'Cena ligera y temprana',
      description: 'Evita comidas copiosas o muy condimentadas 2 a 3 horas antes de dormir para evitar reflujo y digestión pesada en la cama.',
      icon: Icons.restaurant_rounded,
      category: 'Alimentación',
    ),
    SleepAdviceItem(
      title: 'Asocia la cama solo con dormir',
      description: 'Si llevas más de 20 minutos sin conciliar el sueño, levántate, ve a un lugar con luz tenue y lee hasta sentir somnolencia.',
      icon: Icons.bed_rounded,
      category: 'Comportamiento',
    ),
  ];

  /// Datos iniciales sugeridos para cuando no hay conexión o registros
  static List<SleepLog> getDemoLogs() {
    final now = DateTime.now();
    return [
      SleepLog.fromHours(
        date: now,
        bedTime: DateTime(now.year, now.month, now.day - 1, 23, 15),
        wakeTime: DateTime(now.year, now.month, now.day, 7, 10),
        quality: SleepQuality.excelente,
        notes: 'Descanso continuo y muy tranquilo.',
      ),
      SleepLog.fromHours(
        date: now.subtract(const Duration(days: 1)),
        bedTime: DateTime(now.year, now.month, now.day - 2, 23, 40),
        wakeTime: DateTime(now.year, now.month, now.day - 1, 6, 50),
        quality: SleepQuality.bueno,
        notes: 'Ligero despertar a las 4 AM.',
      ),
      SleepLog.fromHours(
        date: now.subtract(const Duration(days: 2)),
        bedTime: DateTime(now.year, now.month, now.day - 3, 0, 20),
        wakeTime: DateTime(now.year, now.month, now.day - 2, 6, 45),
        quality: SleepQuality.regular,
        notes: 'Cena tardía causó inquietud.',
      ),
    ];
  }
}
