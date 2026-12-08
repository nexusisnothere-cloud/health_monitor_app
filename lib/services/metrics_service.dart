import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_data_connect/firebase_data_connect.dart' as dc;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:pedometer/pedometer.dart';

import '../core/app_config.dart';
import '../dataconnect_generated/generated.dart';
import '../firebase_service.dart';
import '../models/daily_metrics.dart';
import '../models/user_profile.dart';
import '../widget_service.dart';
import 'firebase_profile_service.dart';
import 'notification_service.dart';
import 'session_store.dart';

class MetricsService extends ChangeNotifier {
  MetricsService._();

  static final MetricsService instance = MetricsService._();

  static const String _keyDailyAnnounced = 'goal_announced_daily';
  static const String _keyWeeklyAnnounced = 'goal_announced_weekly';
  static const String _keyMonthlyAnnounced = 'goal_announced_monthly';
  static const String _keyGoals = 'saved_goals_json';

  UserProfile profile = UserProfile.empty;
  DailyMetrics today = DailyMetrics.empty(DateTime.now());
  List<DailyMetrics> history = <DailyMetrics>[];
  bool isLoaded = false;
  bool hasSensorReading = false;

  String? _uid;
  StreamSubscription<StepCount>? _stepSubscription;
  int? _bootBaseline;

  int? _pendingBootSteps;
  Timer? _pedometerThrottle;
  DateTime _lastPedometerApply = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _lastWidgetSync;

  Timer? _midnightTimer;
  AppLifecycleListener? _lifecycleListener;

  String _scoped(String key) => '${key}_${_uid ?? 'local'}';

  int get dailyGoal => profile.dailyGoal;
  int get weeklyGoal => profile.weeklyGoal;
  int get monthlyGoal => profile.monthlyGoal;

  int get weeklySteps => _sumFrom(const Duration(days: 7));
  int get monthlySteps => _sumFrom(const Duration(days: 30));

  double get weeklyDistance => _distanceFrom(const Duration(days: 7));
  double get monthlyDistance => _distanceFrom(const Duration(days: 30));

  int get dailyProgressPercent => dailyGoal <= 0
      ? 0
      : ((today.steps / dailyGoal) * 100).clamp(0, 100).round();

  Future<void> load(UserProfile newProfile) async {
    profile = _keepSavedGoals(newProfile);
    _uid = newProfile.uid.isEmpty
        ? await SessionStore.sessionId()
        : newProfile.uid;

    await _applyLocalGoals();

    final rawHistory = await SessionStore.loadList(
      _scoped(AppConfig.keyHistoryJson),
    );
    history = rawHistory.map(DailyMetrics.fromMap).toList();

    final rawToday = await SessionStore.loadMap(
      _scoped(AppConfig.keyTodayJson),
    );
    if (rawToday != null) {
      final parsed = DailyMetrics.fromMap(rawToday);
      today = parsed.date == DailyMetrics.dayOnly(DateTime.now())
          ? parsed
          : DailyMetrics.empty(DateTime.now());
    } else {
      today = DailyMetrics.empty(DateTime.now());
    }

    isLoaded = true;
    notifyListeners();
    await _syncWidgets();
    await _loadRemoteHistory();
    _listenPedometer();
    _startDayRollover();
  }

  Future<void> _applyLocalGoals() async {
    try {
      final raw = await SessionStore.loadMap(_scoped(_keyGoals));
      if (raw == null) return;
      profile = profile.copyWith(
        dailyGoal: (raw['dailyGoal'] as num?)?.toInt(),
        weeklyGoal: (raw['weeklyGoal'] as num?)?.toInt(),
        monthlyGoal: (raw['monthlyGoal'] as num?)?.toInt(),
      );
    } catch (error) {
      debugPrint('Metas: copia local ilegible: $error');
    }
  }

  UserProfile _keepSavedGoals(UserProfile incoming) {
    if (incoming.uid != profile.uid) return incoming;

    const defaultDaily = AppConfig.defaultDailyGoal;
    const defaultWeekly = AppConfig.defaultWeeklyGoal;
    const defaultMonthly = AppConfig.defaultMonthlyGoal;

    final incomingIsDefault = incoming.dailyGoal == defaultDaily &&
        incoming.weeklyGoal == defaultWeekly &&
        incoming.monthlyGoal == defaultMonthly;
    if (!incomingIsDefault) return incoming;

    final currentHasOwnGoals = profile.dailyGoal != defaultDaily ||
        profile.weeklyGoal != defaultWeekly ||
        profile.monthlyGoal != defaultMonthly;
    if (!currentHasOwnGoals) return incoming;

    return incoming.copyWith(
      dailyGoal: profile.dailyGoal,
      weeklyGoal: profile.weeklyGoal,
      monthlyGoal: profile.monthlyGoal,
    );
  }

  void _listenPedometer() {
    _stepSubscription?.cancel();
    _stepSubscription = Pedometer.stepCountStream.listen(
      (event) {
        _queueBootSteps(event.steps);
      },
      onError: (Object error) {
        debugPrint('Podómetro no disponible: $error');
      },
    );
  }

  void _queueBootSteps(int bootSteps) {
    _pendingBootSteps = bootSteps;
    final since = DateTime.now().difference(_lastPedometerApply);
    if (since >= const Duration(milliseconds: 1200)) {
      _flushPendingSteps();
    } else {
      _pedometerThrottle ??= Timer(
        const Duration(milliseconds: 1200),
        _flushPendingSteps,
      );
    }
  }

  void _flushPendingSteps() {
    final steps = _pendingBootSteps;
    _pedometerThrottle?.cancel();
    _pedometerThrottle = null;
    if (steps == null) return;
    _pendingBootSteps = null;
    _lastPedometerApply = DateTime.now();
    unawaited(_applyBootSteps(steps));
  }

  Future<void> _applyBootSteps(int bootSteps) async {
    await ensureFreshDay();
    final key = _scoped('step_baseline_${today.id}');
    final stored = await SessionStore.loadString(key);
    var baseline = int.tryParse(stored ?? '');
    baseline ??= _bootBaseline;
    if (baseline == null) {
      baseline = bootSteps - today.steps;
      await SessionStore.saveString(key, '$baseline');
    }
    _bootBaseline = baseline;
    final steps = (bootSteps - baseline).clamp(0, 500000);
    await setSteps(steps);
  }

  void _startDayRollover() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day)
        .add(const Duration(days: 1));
    _midnightTimer = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 2),
      () {
        unawaited(ensureFreshDay());
        _startDayRollover();
      },
    );
    _lifecycleListener ??= AppLifecycleListener(
      onResume: () => unawaited(ensureFreshDay()),
    );
  }

  Future<void> ensureFreshDay() async {
    if (!isLoaded) return;
    if (DailyMetrics.dayOnly(DateTime.now()) == today.date) return;
    _bootBaseline = null;
    today = DailyMetrics.empty(DateTime.now());
    hasSensorReading = false;
    try {
      await SessionStore.saveMap(
        _scoped(AppConfig.keyTodayJson),
        today.toMap(),
      );
      await _resetAnnouncementsSafe();
      _lastWidgetSync = DateTime.now();
      await _syncWidgetsSafe();
    } catch (error) {
      debugPrint('Cambio de día: $error');
    }
    notifyListeners();
  }

  Future<void> resetAll() async {
    profile = UserProfile.empty;
    today = DailyMetrics.empty(DateTime.now());
    history = <DailyMetrics>[];
    hasSensorReading = false;
    isLoaded = false;
    final scopedToday = _scoped(AppConfig.keyTodayJson);
    final scopedHistory = _scoped(AppConfig.keyHistoryJson);
    final scopedGoals = _scoped(_keyGoals);
    _uid = null;
    _bootBaseline = null;
    _midnightTimer?.cancel();
    _midnightTimer = null;
    _pedometerThrottle?.cancel();
    _pedometerThrottle = null;
    _pendingBootSteps = null;
    _lifecycleListener?.dispose();
    _lifecycleListener = null;
    await _stepSubscription?.cancel();
    _stepSubscription = null;
    await SessionStore.saveList(scopedHistory, const []);
    await SessionStore.saveMap(scopedToday, today.toMap());
    await SessionStore.remove(scopedGoals);
    await WidgetService.resetWidgets();
    notifyListeners();
  }

  Future<void> addSteps(int delta) async {
    if (delta <= 0) return;
    hasSensorReading = true;
    final updated = _withSteps(today.steps + delta);
    await _apply(updated);
  }

  Future<void> setSteps(int steps) async {
    if (steps < 0 || steps == today.steps) return;
    hasSensorReading = true;
    await _apply(_withSteps(steps));
  }

  Future<void> addWater(double liters) async {
    final updated = today.copyWith(
      waterLiters: (today.waterLiters + liters).clamp(0.0, 10.0),
    );
    await _apply(updated);
  }

  Future<void> setSleepMinutes(int minutes) async {
    await _apply(today.copyWith(activeMinutes: minutes < 0 ? 0 : minutes));
  }

  Future<bool> updateGoals({
    int? dailyGoal,
    int? weeklyGoal,
    int? monthlyGoal,
  }) async {
    final previous = profile;
    profile = profile.copyWith(
      dailyGoal: dailyGoal,
      weeklyGoal: weeklyGoal,
      monthlyGoal: monthlyGoal,
    );
    try {
      await SessionStore.saveProfile(profile);
      await SessionStore.saveMap(_scoped(_keyGoals), {
        'dailyGoal': profile.dailyGoal,
        'weeklyGoal': profile.weeklyGoal,
        'monthlyGoal': profile.monthlyGoal,
      });
    } catch (error) {
      debugPrint('Metas: no se pudo escribir la copia local: $error');
      profile = previous;
      notifyListeners();
      return false;
    }
    notifyListeners();
    unawaited(_saveProfileRemote(profile));
    unawaited(_syncWidgetsSafe());
    unawaited(_resetAnnouncementsSafe());
    return true;
  }

  DailyMetrics _withSteps(int steps) {
    final calories = DailyMetrics.caloriesFor(
      steps: steps,
      weightKg: profile.peso,
      heightCm: profile.estatura,
      age: profile.edad,
    );
    final distance = DailyMetrics.distanceFor(
      steps: steps,
      heightCm: profile.estatura,
    );
    final activeMinutes = (steps / 100).round();
    return today.copyWith(
      steps: steps,
      calories: calories,
      distanceKm: distance,
      activeMinutes: activeMinutes,
    );
  }

  Future<void> _apply(DailyMetrics updated) async {
    today = updated;
    history = [...history.where((item) => item.id != updated.id), updated]
      ..sort((a, b) => a.date.compareTo(b.date));
    if (history.length > 60) {
      history = history.sublist(history.length - 60);
    }

    await SessionStore.saveMap(_scoped(AppConfig.keyTodayJson), today.toMap());
    await SessionStore.saveList(_scoped(AppConfig.keyHistoryJson), _asMaps());
    await _syncWidgetsThrottled();
    notifyListeners();
    await _evaluateGoals();
    unawaited(_pushRemote(updated));
  }

  Future<void> _syncWidgetsThrottled() async {
    final now = DateTime.now();
    final last = _lastWidgetSync;
    if (last != null && now.difference(last) < const Duration(seconds: 10)) {
      return;
    }
    _lastWidgetSync = now;
    await _syncWidgetsSafe();
  }

  List<Map<String, dynamic>> _asMaps() =>
      history.map((item) => item.toMap()).toList();

  int _sumFrom(Duration window) {
    final limit = DailyMetrics.dayOnly(DateTime.now().subtract(window));
    return history
        .where((item) => !item.date.isBefore(limit))
        .fold<int>(0, (total, item) => total + item.steps);
  }

  double _distanceFrom(Duration window) {
    final limit = DailyMetrics.dayOnly(DateTime.now().subtract(window));
    return history
        .where((item) => !item.date.isBefore(limit))
        .fold<double>(0, (total, item) => total + item.distanceKm);
  }

  Future<void> _evaluateGoals() async {
    await _announceOnce(
      key: _keyDailyAnnounced,
      period: 'diaria',
      reached: today.steps >= dailyGoal && dailyGoal > 0,
      steps: today.steps,
      goal: dailyGoal,
    );
    final weekly = weeklySteps;
    await _announceOnce(
      key: _keyWeeklyAnnounced,
      period: 'semanal',
      reached: weekly >= weeklyGoal && weeklyGoal > 0,
      steps: weekly,
      goal: weeklyGoal,
    );
    final monthly = monthlySteps;
    await _announceOnce(
      key: _keyMonthlyAnnounced,
      period: 'mensual',
      reached: monthly >= monthlyGoal && monthlyGoal > 0,
      steps: monthly,
      goal: monthlyGoal,
    );
  }

  Future<void> _announceOnce({
    required String key,
    required String period,
    required bool reached,
    required int steps,
    required int goal,
  }) async {
    if (!reached) return;
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final scopedKey = _scoped(key);
    final last = await SessionStore.loadString(scopedKey);
    if (last == stamp) return;
    await SessionStore.saveString(scopedKey, stamp);
    await NotificationService.showCongratulations(
      title: '¡Meta $period cumplida!',
      body: NotificationService.congratulationsBody(
        period: period,
        steps: steps,
        goal: goal,
      ),
    );
  }

  Future<void> _resetAnnouncements() async {
    await SessionStore.saveString(_scoped(_keyDailyAnnounced), '');
    await SessionStore.saveString(_scoped(_keyWeeklyAnnounced), '');
    await SessionStore.saveString(_scoped(_keyMonthlyAnnounced), '');
  }

  Future<void> _syncWidgetsSafe() async {
    try {
      await _syncWidgets();
    } catch (error) {
      debugPrint('Metas: no se pudieron refrescar los widgets: $error');
    }
  }

  Future<void> _resetAnnouncementsSafe() async {
    try {
      await _resetAnnouncements();
    } catch (error) {
      debugPrint('Metas: no se pudieron reiniciar los avisos: $error');
    }
  }

  Future<void> _saveProfileRemote(UserProfile updated) async {
    try {
      await FirebaseProfileService.instance.save(updated);
    } catch (error) {
      debugPrint('Metas: no se pudieron guardar en la nube: $error');
    }
  }

  Future<void> _syncWidgets() async {
    await WidgetService.updateHealthWidgets(
      steps: today.steps,
      kilometers: today.distanceKm,
      calories: today.calories,
      waterLiters: today.waterLiters,
    );
  }

  Future<void> _pushRemote(DailyMetrics metrics) async {
    final uid = _uid ?? FirebaseService.currentUser?.uid;
    if (uid == null || !FirebaseService.isReady) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('healthSamples')
          .doc(metrics.id)
          .set(metrics.toMap(), SetOptions(merge: true));
    } catch (error) {
      debugPrint('Muestras: no se pudo guardar en Firestore: $error');
    }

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
    } catch (error) {
      debugPrint('PostgreSQL (Data Connect) no disponible: $error');
    }
  }

  Future<void> _loadRemoteHistory() async {
    final uid = _uid ?? FirebaseService.currentUser?.uid;
    if (uid == null || !FirebaseService.isReady) return;

    Future<QuerySnapshot<Map<String, dynamic>>> fetch(Source source) {
      return FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('healthSamples')
          .orderBy('date', descending: true)
          .limit(30)
          .get(GetOptions(source: source));
    }

    try {
      await _mergeRemoteHistory(await fetch(Source.cache));
    } catch (error) {
      debugPrint('Historial en caché no disponible: $error');
    }
    try {
      await _mergeRemoteHistory(await fetch(Source.server));
    } catch (error) {
      debugPrint('Historial remoto no disponible: $error');
    }
  }

  Future<void> _mergeRemoteHistory(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    if (snapshot.docs.isEmpty) return;
    final remote = snapshot.docs
        .map((doc) => DailyMetrics.fromMap(doc.data()))
        .toList();
    final merged = <String, DailyMetrics>{
      for (final item in history) item.id: item,
      for (final item in remote) item.id: item,
    };
    history = merged.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final todayId = DailyMetrics.dayOnly(DateTime.now()).toIso8601String();
    final match = history.where(
      (item) => item.date.toIso8601String() == todayId,
    );
    if (match.isNotEmpty && match.first.steps > today.steps) {
      today = match.first;
    }
    await SessionStore.saveList(
      _scoped(AppConfig.keyHistoryJson),
      _asMaps(),
    );
    await _syncWidgets();
    notifyListeners();
  }
}