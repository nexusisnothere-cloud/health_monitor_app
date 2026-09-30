import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/daily_metrics.dart';
import 'session_store.dart';

/// Coach de salud [EXPERIMENTAL].
///
/// Funciona sin internet ni claves: [localTip] aplica reglas sencillas sobre
/// los datos del día (pasos, agua, sueño) y devuelve un consejo en español.
/// Si la persona pega su propia clave de Gemini en Personalización, se
/// consulta la API generativa para redactar un consejo más personal; si la
/// llamada falla, se cae de vuelta al consejo local.
class HealthCoachService {
  HealthCoachService._();

  static const String _keyApiKey = 'coach_gemini_api_key';
  static const String _keyCacheDay = 'coach_cache_day';
  static const String _keyCacheText = 'coach_cache_text';
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/'
      'gemini-2.0-flash:generateContent';

  static String _apiKey = '';

  /// ¿Hay una clave propia configurada?
  static bool get hasAiKey => _apiKey.isNotEmpty;

  static Future<String> loadApiKey() async =>
      await SessionStore.loadString(_keyApiKey) ?? '';

  static Future<void> saveApiKey(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await SessionStore.remove(_keyApiKey);
      await SessionStore.remove(_keyCacheText);
    } else {
      await SessionStore.saveString(_keyApiKey, trimmed);
      await SessionStore.remove(_keyCacheText);
    }
    _apiKey = trimmed;
  }

  /// Carga la clave guardada (una vez al abrir la app).
  static Future<void> warmUp() async {
    _apiKey = await loadApiKey();
  }

  /// Consejo del día, con caché por día natural (hora local).
  static Future<CoachAnswer> tipOfTheDay({
    required DailyMetrics today,
    required int dailyGoal,
    required double waterGoalLiters,
    double sleepHours = 0,
  }) async {
    final fallback = localTip(
      today: today,
      dailyGoal: dailyGoal,
      waterGoalLiters: waterGoalLiters,
      sleepHours: sleepHours,
    );
    final cache = await _cached();
    if (cache != null) {
      return CoachAnswer(text: cache, fromAi: hasAiKey);
    }
    if (!hasAiKey) {
      return CoachAnswer(text: fallback, fromAi: false);
    }
    final ai = await _askAi(
      _buildPrompt(
        today: today,
        dailyGoal: dailyGoal,
        waterGoalLiters: waterGoalLiters,
        sleepHours: sleepHours,
      ),
    );
    if (ai == null) return CoachAnswer(text: fallback, fromAi: false);
    await SessionStore.saveString(_keyCacheDay, _todayKey());
    await SessionStore.saveString(_keyCacheText, ai);
    return CoachAnswer(text: ai, fromAi: true);
  }

  /// Consejo instantáneo basado en reglas: funciona siempre, sin red.
  static String localTip({
    required DailyMetrics today,
    required int dailyGoal,
    required double waterGoalLiters,
    double sleepHours = 0,
  }) {
    final progress = dailyGoal <= 0 ? 0.0 : today.steps / dailyGoal;
    final waterProgress = waterGoalLiters <= 0
        ? 1.0
        : today.waterLiters / waterGoalLiters;

    if (sleepHours > 0 && sleepHours < 6) {
      return 'Dormiste ${sleepHours.toStringAsFixed(1)} h. Una siesta de '
          '20 minutos o acostarte antes puede cambiar tu tarde.';
    }
    if (today.steps == 0) {
      return 'Aún no hay pasos registrados. Una caminata de 10 minutos ya '
          'cuenta como actividad física.';
    }
    if (progress >= 1) {
      return '¡Cumpliste tu meta de $dailyGoal pasos! Un estiramiento suave '
          'ayuda a que los músculos no se carguen.';
    }
    if (progress >= 0.75) {
      final missing = (dailyGoal - today.steps).clamp(0, dailyGoal);
      return 'Vas por $missing pasos de tu meta. Una vuelta a la manzana '
          'es más que suficiente.';
    }
    if (waterProgress < 0.5) {
      return 'Llevas ${today.waterLiters.toStringAsFixed(1)} de '
          '${waterGoalLiters.toStringAsFixed(1)} litros de agua. Un vaso '
          'cada vez es más fácil de recordar.';
    }
    if (progress < 0.5) {
      return 'Llevas ${(progress * 100).round()}% de tu meta diaria. '
          'Camina en llamadas o durante las pausas.';
    }
    return 'Buen ritmo: ${today.steps} pasos y '
        '${today.waterLiters.toStringAsFixed(1)} L de agua. '
        'Mantén el ritmo y descansa bien esta noche.';
  }

  static String _buildPrompt({
    required DailyMetrics today,
    required int dailyGoal,
    required double waterGoalLiters,
    double sleepHours = 0,
  }) {
    return 'Eres un coach de salud amable y breve. En español, con máximo dos '
        'frases y sin diagnósticos ni medicamentos, da un consejo concreto. '
        'Datos de hoy: ${today.steps} pasos (meta $dailyGoal), '
        '${today.waterLiters.toStringAsFixed(1)} litros de agua '
        '(meta $waterGoalLiters), '
        '${today.calories} calorías, ${sleepHours.toStringAsFixed(1)} h de '
        'sueño.';
  }

  /// Consulta la API de Gemini. Devuelve null ante cualquier error.
  static Future<String?> _askAi(String prompt) async {
    final client = HttpClient();
    try {
      final request = await client.postUrl(Uri.parse('$_endpoint?key=$_apiKey'));
      request.headers.contentType = ContentType.json;
      request.write(
        jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {'maxOutputTokens': 120, 'temperature': 0.7},
        }),
      );
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        debugPrint('Coach IA: HTTP ${response.statusCode}');
        return null;
      }
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) return null;
      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) return null;
      final text = (parts.first['text'] as String?)?.trim();
      if (text == null || text.isEmpty) return null;
      return text;
    } catch (error) {
      debugPrint('Coach IA no disponible: $error');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Cachea un consejo por día natural (hora local).
  static Future<String?> _cached() async {
    final day = await SessionStore.loadString(_keyCacheDay);
    if (day != _todayKey()) return null;
    return await SessionStore.loadString(_keyCacheText);
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }
}

/// Un consejo del coach, indicando si lo redactó la IA o las reglas locales.
class CoachAnswer {
  const CoachAnswer({required this.text, required this.fromAi});

  final String text;
  final bool fromAi;
}

