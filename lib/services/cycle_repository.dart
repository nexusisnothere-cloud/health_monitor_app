import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../firebase_service.dart';
import '../menstrual_cycle_service.dart';
import 'session_store.dart';

/// Calendario menstrual guardado en el dispositivo y, si hay sesión,
/// también en Firestore. Una cuenta nueva empieza sin registros.
class CycleRepository extends ChangeNotifier {
  CycleRepository._();

  static final CycleRepository instance = CycleRepository._();

  List<PeriodLog> logs = const [];
  bool isLoaded = false;

  CycleStats stats({DateTime? today}) =>
      MenstrualCycleService.computeStats(logs, today: today);

  Future<void> load() async {
    final raw = await SessionStore.loadList(AppConfig.keyCycleLogsJson);
    logs = raw.map(_fromLocal).toList()
      ..sort((a, b) => b.start.compareTo(a.start));
    isLoaded = true;
    notifyListeners();
  }

  Future<void> startToday() async {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    if (logs.any((log) => log.end == null)) return;
    final entry = PeriodLog(
      id: 'local-${day.millisecondsSinceEpoch}',
      start: day,
    );
    logs = [entry, ...logs];
    await _persist();
    notifyListeners();
    try {
      await MenstrualCycleService.startPeriodToday();
    } catch (error) {
      debugPrint('Ciclo: no se pudo copiar el inicio a Firestore: $error');
    }
  }

  Future<void> endToday() async {
    if (logs.isEmpty) return;
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final openIndex = logs.indexWhere((log) => log.end == null);
    if (openIndex < 0) return;
    final open = logs[openIndex];
    logs = [...logs]
      ..[openIndex] = PeriodLog(id: open.id, start: open.start, end: day);
    await _persist();
    notifyListeners();
    try {
      await MenstrualCycleService.endOpenPeriodToday();
    } catch (error) {
      debugPrint('Ciclo: no se pudo copiar el cierre a Firestore: $error');
    }
  }

  bool get hasOpenPeriod => logs.any((log) => log.end == null);

  Future<void> _persist() async {
    await SessionStore.saveList(
      AppConfig.keyCycleLogsJson,
      logs.map(_toLocal).toList(),
    );
  }

  Map<String, dynamic> _toLocal(PeriodLog log) => {
    'id': log.id,
    'start': log.start.toIso8601String(),
    if (log.end != null) 'end': log.end!.toIso8601String(),
  };

  PeriodLog _fromLocal(Map<String, dynamic> map) {
    final start =
        DateTime.tryParse(map['start'] as String? ?? '') ?? DateTime.now();
    final endRaw = map['end'] as String?;
    return PeriodLog(
      id: map['id'] as String? ?? '',
      start: start,
      end: endRaw == null ? null : DateTime.tryParse(endRaw),
    );
  }

  bool get cloudReady => FirebaseService.isReady;
}
