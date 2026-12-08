import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_config.dart';
import '../models/user_profile.dart';

class SessionStore {
  SessionStore._();

  static SharedPreferences? _cached;

  static Future<SharedPreferences?> _prefs() async {
    if (_cached != null) return _cached;
    try {
      _cached = await SharedPreferences.getInstance();
    } catch (error) {
      debugPrint('Almacenamiento local no disponible: $error');
      _cached = null;
    }
    return _cached;
  }

  static Future<bool> isRegistered() async {
    final prefs = await _prefs();
    if (prefs == null) return false;
    return prefs.getBool(AppConfig.keyRegistered) ?? false;
  }

  static Future<void> markRegistered() async {
    final prefs = await _prefs();
    await prefs?.setBool(AppConfig.keyRegistered, true);
  }

  static Future<String?> sessionId() async {
    final prefs = await _prefs();
    return prefs?.getString(AppConfig.keySessionId);
  }

  static Future<void> saveSessionId(String id) async {
    final prefs = await _prefs();
    await prefs?.setString(AppConfig.keySessionId, id);
  }

  static Future<UserProfile?> loadProfile() async {
    final prefs = await _prefs();
    final raw = prefs?.getString(AppConfig.keyProfileJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromMap(decoded);
    } catch (error) {
      debugPrint('Perfil local ilegible: $error');
      return null;
    }
  }

  static Future<void> saveProfile(UserProfile profile) async {
    final prefs = await _prefs();
    if (prefs == null) return;
    final map = Map<String, dynamic>.from(profile.toMap())..remove('updatedAt');
    await prefs.setString(AppConfig.keyProfileJson, jsonEncode(map));
    await prefs.setBool(AppConfig.keyRegistered, true);
  }

  static Future<List<Map<String, dynamic>>> loadList(String key) async {
    final prefs = await _prefs();
    final raw = prefs?.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (error) {
      debugPrint('Lista local ilegible ($key): $error');
      return [];
    }
  }

  static Future<void> saveList(
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await _prefs();
    await prefs?.setString(key, jsonEncode(items));
  }

  static Future<Map<String, dynamic>?> loadMap(String key) async {
    final prefs = await _prefs();
    final raw = prefs?.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (error) {
      debugPrint('Mapa local ilegible ($key): $error');
      return null;
    }
  }

  static Future<void> saveMap(String key, Map<String, dynamic> value) async {
    final prefs = await _prefs();
    await prefs?.setString(key, jsonEncode(value));
  }

  static Future<void> saveString(String key, String value) async {
    final prefs = await _prefs();
    await prefs?.setString(key, value);
  }

  static Future<String?> loadString(String key) async {
    final prefs = await _prefs();
    return prefs?.getString(key);
  }

  static Future<void> remove(String key) async {
    final prefs = await _prefs();
    await prefs?.remove(key);
  }

  static Future<bool?> loadBool(String key) async {
    final prefs = await _prefs();
    return prefs?.getBool(key);
  }

  static Future<void> saveBool(String key, bool value) async {
    final prefs = await _prefs();
    await prefs?.setBool(key, value);
  }

  static Future<int?> loadInt(String key) async {
    final prefs = await _prefs();
    return prefs?.getInt(key);
  }

  static Future<void> saveInt(String key, int value) async {
    final prefs = await _prefs();
    await prefs?.setInt(key, value);
  }

  static Future<void> clear() async {
    final prefs = await _prefs();
    if (prefs == null) return;
    for (final key in [
      AppConfig.keyRegistered,
      AppConfig.keyProfileJson,
      AppConfig.keySessionId,
      AppConfig.keyTodayJson,
      AppConfig.keyHistoryJson,
      AppConfig.keySleepLogsJson,
      AppConfig.keyCycleLogsJson,
      AppConfig.keySensorCalibrationJson,
      AppConfig.keyPermissionAsked,
      AppConfig.keyLastAccountJson,
    ]) {
      await prefs.remove(key);
    }
  }
}