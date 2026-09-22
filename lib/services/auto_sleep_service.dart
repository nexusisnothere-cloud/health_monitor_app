import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/app_config.dart';
import '../sleep_service.dart';
import 'session_store.dart';
import 'sleep_repository.dart';

/// Estado del sueño automático: hora en que empezó la quietud y si ya
/// se notificó el posible registro de esta noche.
class AutoSleepState {
  const AutoSleepState({this.stillSince, this.promptedFor});

  final DateTime? stillSince;
  final String? promptedFor;

  factory AutoSleepState.fromMap(Map<String, dynamic> map) {
    final rawStill = map['stillSince'] as String?;
    return AutoSleepState(
      stillSince: rawStill == null ? null : DateTime.tryParse(rawStill),
      promptedFor: map['promptedFor'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'stillSince': stillSince?.toIso8601String(),
    'promptedFor': promptedFor,
  };
}

/// Detección automática de la hora de dormir con el acelerómetro:
/// si el teléfono queda quieto de noche durante un rato, al despertar se
/// ofrece registrar ese sueño con un toque (sin escribir horas).
class AutoSleepService extends ChangeNotifier {
  AutoSleepService._();

  static final AutoSleepService instance = AutoSleepService._();

  /// Minutos de quietud para considerar que empezó el sueño.
  static const int stillMinutesThreshold = 25;

  /// Ventana nocturna en la que se observa la quietud (21:00 → 05:00).
  static const int nightStartHour = 21;

  StreamSubscription<AccelerometerEvent>? _subscription;
  AutoSleepState _state = const AutoSleepState();
  bool _running = false;

  /// Sueño pendiente de confirmar tras despertar (null si no hay).
  SleepLog? pendingLog;

  bool get tracking => _running;

  Future<void> start() async {
    if (_running) return;
    _running = true;
    await restore();
    _subscription?.cancel();
    _subscription = accelerometerEventStream().listen(
      _onSample,
      onError: (_) {},
      cancelOnError: false,
    );
  }

  Future<void> stop() async {
    _running = false;
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> restore() async {
    final raw = await SessionStore.loadMap(AppConfig.keyAutoSleepJson);
    if (raw != null) {
      _state = AutoSleepState.fromMap(raw);
    }
  }

  Future<void> _persist() async {
    await SessionStore.saveMap(AppConfig.keyAutoSleepJson, _state.toMap());
  }

  void _onSample(AccelerometerEvent event) {
    final now = DateTime.now();
    final still = _isStill(event);
    if (_isMorning(now) && _state.stillSince != null) {
      _onWake(now);
      return;
    }
    if (!_isNight(now)) {
      if (_state.stillSince != null) {
        _state = AutoSleepState(promptedFor: _state.promptedFor);
        unawaited(_persist());
      }
      return;
    }
    if (still) {
      _state = AutoSleepState(
        stillSince: _state.stillSince ?? now,
        promptedFor: _state.promptedFor,
      );
      unawaited(_persist());
    } else if (_state.stillSince != null) {
      // Se movió antes del umbral: aún no se durmió, se reinicia el conteo.
      if (now.difference(_state.stillSince!).inMinutes <
          stillMinutesThreshold) {
        _state = AutoSleepState(promptedFor: _state.promptedFor);
        unawaited(_persist());
      }
    }
  }

  /// El teléfono está prácticamente inmóvil (acostado sobre una superficie).
  bool _isStill(AccelerometerEvent event) {
    final magnitude = math.sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
    // Gravedad ≈ 9.8 m/s²: quieto si la variación es mínima.
    return (magnitude - 9.81).abs() < 1.2;
  }

  bool _isNight(DateTime now) =>
      now.hour >= nightStartHour || now.hour < 5;

  bool _isMorning(DateTime now) => now.hour >= 5 && now.hour < 12;

  /// Al despertar con quietud suficiente: construye el registro pendiente
  /// (máximo una vez por noche) para confirmar con un toque.
  void _onWake(DateTime now) {
    final bedTime = _state.stillSince!;
    if (now.difference(bedTime).inMinutes < stillMinutesThreshold) {
      _state = const AutoSleepState();
      unawaited(_persist());
      return;
    }
    final nightKey =
        '${bedTime.year}-${bedTime.month.toString().padLeft(2, '0')}-'
        '${bedTime.day.toString().padLeft(2, '0')}';
    if (_state.promptedFor == nightKey) {
      _state = AutoSleepState(promptedFor: nightKey);
      unawaited(_persist());
      return;
    }
    pendingLog = SleepLog.fromHours(
      date: now,
      bedTime: bedTime,
      wakeTime: now,
      quality: SleepQuality.bueno,
    );
    _state = AutoSleepState(promptedFor: nightKey);
    unawaited(_persist());
    notifyListeners();
  }

  /// Guarda el sueño detectado en el historial (local + nube).
  Future<void> confirmPending() async {
    final log = pendingLog;
    if (log == null) return;
    pendingLog = null;
    notifyListeners();
    await SleepRepository.instance.save(log);
  }

  /// Descarta el sueño detectado (falsa alarma: película, lectura, etc.).
  void dismissPending() {
    pendingLog = null;
    notifyListeners();
  }
}
