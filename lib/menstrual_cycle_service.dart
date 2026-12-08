import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_service.dart';

/// Fases del ciclo menstrual estimadas a partir de los registros.
enum CyclePhase { menstrual, folicular, ovulacion, lutea }

extension CyclePhaseLabel on CyclePhase {
  String get label {
    switch (this) {
      case CyclePhase.menstrual:
        return 'Menstrual';
      case CyclePhase.folicular:
        return 'Folicular';
      case CyclePhase.ovulacion:
        return 'Ovulación';
      case CyclePhase.lutea:
        return 'Lútea';
    }
  }

  String get description {
    switch (this) {
      case CyclePhase.menstrual:
        return 'Sangrado activo. Prioriza descanso, hierro e hidratación.';
      case CyclePhase.folicular:
        return 'Energía en aumento. Buena etapa para actividad moderada.';
      case CyclePhase.ovulacion:
        return 'Ventana fértil estimada. Máxima energía en muchos ciclos.';
      case CyclePhase.lutea:
        return 'Posibles síntomas premenstruales. Favorece el descanso.';
    }
  }

  Color get color {
    switch (this) {
      case CyclePhase.menstrual:
        return const Color(0xFFC2185B);
      case CyclePhase.folicular:
        return const Color(0xFF00897B);
      case CyclePhase.ovulacion:
        return const Color(0xFF7B1FA2);
      case CyclePhase.lutea:
        return const Color(0xFFEF6C00);
    }
  }
}

/// Rango de días con sangrado (registrado o previsto).
class PeriodRange {
  final DateTime start;
  final DateTime end;
  const PeriodRange({required this.start, required this.end});

  bool covers(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(start) && !d.isAfter(end);
  }
}

/// Registro de un periodo (inicio y, opcionalmente, fin).
class PeriodLog {
  final String id;
  final DateTime start;
  final DateTime? end;

  const PeriodLog({required this.id, required this.start, this.end});

  Map<String, dynamic> toMap() => {
    'start': Timestamp.fromDate(start),
    if (end != null) 'end': Timestamp.fromDate(end!),
  };

  factory PeriodLog.fromMap(Map<String, dynamic> map, [String id = '']) {
    final rawStart = map['start'];
    final rawEnd = map['end'];
    return PeriodLog(
      id: id,
      start: rawStart is Timestamp ? rawStart.toDate() : DateTime.now(),
      end: rawEnd is Timestamp ? rawEnd.toDate() : null,
    );
  }

  DateTime get dayStart => DateTime(start.year, start.month, start.day);

  /// Fin efectivo: si la usuaria no cerró el registro se estima con la
  /// duración promedio (5 días) para poder pintar el calendario.
  DateTime effectiveEnd(double fallbackPeriodDays) {
    final extra = fallbackPeriodDays.round().clamp(1, 10) - 1;
    if (end != null) {
      return DateTime(end!.year, end!.month, end!.day);
    }
    final dayStart = DateTime(start.year, start.month, start.day);
    return dayStart.add(Duration(days: extra));
  }
}

/// Estadísticas y predicciones del ciclo calculadas con los registros.
class CycleStats {
  final bool hasData;
  final double averageCycleDays;
  final double averagePeriodDays;
  final DateTime? lastPeriodStart;
  final DateTime? nextPeriodStart;
  final DateTime? fertileStart;
  final DateTime? fertileEnd;
  final bool onPeriodNow;
  final int dayOfCycle;
  final CyclePhase currentPhase;
  final List<PeriodRange> predictedPeriods;

  const CycleStats({
    required this.hasData,
    required this.averageCycleDays,
    required this.averagePeriodDays,
    this.lastPeriodStart,
    this.nextPeriodStart,
    this.fertileStart,
    this.fertileEnd,
    required this.onPeriodNow,
    required this.dayOfCycle,
    required this.currentPhase,
    required this.predictedPeriods,
  });

  factory CycleStats.empty(DateTime today) => CycleStats(
    hasData: false,
    averageCycleDays: 28,
    averagePeriodDays: 5,
    onPeriodNow: false,
    dayOfCycle: 0,
    currentPhase: CyclePhase.folicular,
    predictedPeriods: const [],
  );
}

/// Recomendaciones de salud para mujeres por fase del ciclo.
class WomenHealthTip {
  final CyclePhase phase;
  final String title;
  final String description;

  const WomenHealthTip({
    required this.phase,
    required this.title,
    required this.description,
  });
}

class MenstrualCycleService {
  MenstrualCycleService._();

  static const String medicalDisclaimer =
      'Las predicciones son estimaciones basadas en tus registros promedio. '
      'No sustituyen un método anticonceptivo ni un diagnóstico médico. '
      'Consulta a tu profesional de salud ante ciclos muy irregulares, '
      'dolor intenso o sangrado anormal.';

  static CollectionReference<Map<String, dynamic>> _collection(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cycleLogs');
  }

  static Stream<List<PeriodLog>> watchLogs(String uid) {
    return _collection(uid)
        .orderBy('start', descending: true)
        .limit(24)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => PeriodLog.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  /// Registra que el periodo inició hoy (evita duplicados abiertos).
  static Future<void> startPeriodToday() async {
    final user = FirebaseService.currentUser;
    if (user == null) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final open = await _collection(user.uid)
        .where('end', isNull: true)
        .limit(1)
        .get();
    if (open.docs.isNotEmpty) return;
    await _collection(user.uid).add({'start': Timestamp.fromDate(today)});
  }

  /// Cierra el último registro abierto con la fecha de hoy.
  static Future<void> endOpenPeriodToday() async {
    final user = FirebaseService.currentUser;
    if (user == null) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final open = await _collection(user.uid)
        .where('end', isNull: true)
        .orderBy('start', descending: true)
        .limit(1)
        .get();
    if (open.docs.isEmpty) return;
    await _collection(user.uid)
        .doc(open.docs.first.id)
        .update({'end': Timestamp.fromDate(today)});
  }

  static Future<bool> hasOpenPeriod() async {
    final user = FirebaseService.currentUser;
    if (user == null) return false;
    final open = await _collection(user.uid)
        .where('end', isNull: true)
        .limit(1)
        .get();
    return open.docs.isNotEmpty;
  }

  /// Motor de predicción puro (probado sin Firebase).
  static CycleStats computeStats(List<PeriodLog> logs, {DateTime? today}) {
    final now = _day(today ?? DateTime.now());
    final sorted = [...logs]..sort((a, b) => a.start.compareTo(b.start));
    if (sorted.isEmpty) return CycleStats.empty(now);

    // Duración promedio del ciclo (día inicio a día inicio).
    final cycleLengths = <int>[];
    for (var i = 1; i < sorted.length; i++) {
      final diff = sorted[i].dayStart.difference(sorted[i - 1].dayStart).inDays;
      if (diff >= 15 && diff <= 60) cycleLengths.add(diff);
    }
    final averageCycle = cycleLengths.isEmpty
        ? 28.0
        : cycleLengths.reduce((a, b) => a + b) / cycleLengths.length;

    // Duración promedio del sangrado (solo registros cerrados).
    final periodLengths = <int>[];
    for (final log in sorted) {
      if (log.end == null) continue;
      final days = _day(log.end!).difference(log.dayStart).inDays + 1;
      if (days >= 1 && days <= 12) periodLengths.add(days);
    }
    final averagePeriod = periodLengths.isEmpty
        ? 5.0
        : periodLengths.reduce((a, b) => a + b) / periodLengths.length;

    final last = sorted.last;
    final lastStart = last.dayStart;
    final estimatedEnd = last.effectiveEnd(averagePeriod);
    final isOpen = last.end == null;
    final onPeriodNow =
        !now.isBefore(lastStart) &&
        !now.isAfter(estimatedEnd) &&
        (!isOpen || now.difference(lastStart).inDays <= 10);

    final nextPeriod = lastStart.add(Duration(days: averageCycle.round()));
    final ovulation = nextPeriod.subtract(const Duration(days: 14));
    final fertileStart = ovulation.subtract(const Duration(days: 2));
    final fertileEnd = ovulation.add(const Duration(days: 2));
    final dayOfCycle = now.isBefore(lastStart)
        ? 0
        : now.difference(lastStart).inDays + 1;

    CyclePhase phase;
    if (onPeriodNow) {
      phase = CyclePhase.menstrual;
    } else if (!now.isBefore(ovulation) && !now.isAfter(fertileEnd)) {
      phase = CyclePhase.ovulacion;
    } else if (now.isBefore(ovulation)) {
      phase = CyclePhase.folicular;
    } else {
      phase = CyclePhase.lutea;
    }

    // Predicciones para los próximos 3 ciclos.
    final predicted = <PeriodRange>[];
    for (var k = 1; k <= 3; k++) {
      final start = lastStart.add(Duration(days: (averageCycle * k).round()));
      final end = start.add(
        Duration(days: averagePeriod.round().clamp(1, 10) - 1),
      );
      predicted.add(PeriodRange(start: start, end: end));
    }

    return CycleStats(
      hasData: true,
      averageCycleDays: averageCycle,
      averagePeriodDays: averagePeriod,
      lastPeriodStart: lastStart,
      nextPeriodStart: nextPeriod,
      fertileStart: fertileStart,
      fertileEnd: fertileEnd,
      onPeriodNow: onPeriodNow,
      dayOfCycle: dayOfCycle,
      currentPhase: phase,
      predictedPeriods: predicted,
    );
  }

  static const List<WomenHealthTip> tips = [
    WomenHealthTip(
      phase: CyclePhase.menstrual,
      title: 'Reponer hierro y mantenerte hidratada',
      description:
          'Durante el sangrado conviene incluir alimentos ricos en hierro '
          '(lentejas, espinacas, carnes magras) y agua suficiente.',
    ),
    WomenHealthTip(
      phase: CyclePhase.menstrual,
      title: 'Movimiento suave',
      description:
          'Caminatas ligeras, estiramientos o yoga suave pueden reducir '
          'los cólicos. Escucha tu cuerpo y descansa si lo necesitas.',
    ),
    WomenHealthTip(
      phase: CyclePhase.folicular,
      title: 'Aprovecha la energía creciente',
      description:
          'Es una buena etapa para actividad moderada: caminar más, '
          'fortalecimiento suave y retomar rutinas.',
    ),
    WomenHealthTip(
      phase: CyclePhase.ovulacion,
      title: 'Ventana fértil',
      description:
          'La ovulación ocurre cerca de 14 días antes del siguiente '
          'periodo. Recuerda que la predicción no es un anticonceptivo.',
    ),
    WomenHealthTip(
      phase: CyclePhase.lutea,
      title: 'Autocuidado premenstrual',
      description:
          'Sueño constante, comidas regulares y menos cafeína ayudan con '
          'hinchazón y cambios de ánimo.',
    ),
    WomenHealthTip(
      phase: CyclePhase.lutea,
      title: 'Registro de síntomas',
      description:
          'Anota cólicos, ánimo y energía. Los patrones ayudan a tu '
          'profesional de salud a atenderte mejor.',
    ),
  ];

  static const List<String> generalWellness = [
    'Come alimentos variados con hierro, calcio y proteína suficiente.',
    'Bebe agua a lo largo del día, sobre todo si hay calor o ejercicio.',
    'Duerme de 7 a 9 horas con horarios constantes.',
    'Realiza actividad física regular adaptada a tu fase del ciclo.',
    'Acude a tu chequeo ginecológico anual y ante cualquier cambio notable.',
  ];

  static List<WomenHealthTip> tipsForPhase(CyclePhase phase) =>
      tips.where((tip) => tip.phase == phase).toList();

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
