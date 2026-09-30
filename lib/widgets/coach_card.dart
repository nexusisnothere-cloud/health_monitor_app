import 'dart:async';

import 'package:flutter/material.dart';

import '../core/motion.dart';
import '../services/health_coach_service.dart';
import '../services/metrics_service.dart';
import 'expressive_field.dart';

/// Tarjeta "Coach de salud" [EXPERIMENTAL] en Inicio.
///
/// Muestra un consejo corto basado en los datos del día. Sin clave de Gemini
/// funciona con reglas locales (instantáneo y sin red); con clave, el consejo
/// lo redacta Gemini y se cachea hasta el día siguiente.
class CoachCard extends StatefulWidget {
  const CoachCard({super.key});

  @override
  State<CoachCard> createState() => _CoachCardState();
}

class _CoachCardState extends State<CoachCard> {
  late CoachAnswer _answer;

  @override
  void initState() {
    super.initState();
    // Primero el consejo local: es síncrono y sin red, así que la tarjeta
    // nunca muestra un spinner (ni rompe las pruebas de widgets).
    final metrics = MetricsService.instance;
    _answer = CoachAnswer(
      text: HealthCoachService.localTip(
        today: metrics.today,
        dailyGoal: metrics.dailyGoal,
        waterGoalLiters: metrics.profile.waterGoalLiters,
      ),
      fromAi: false,
    );
    unawaited(_refresh());
  }

  /// Si hay clave de Gemini, reemplaza el consejo local por el de la IA.
  Future<void> _refresh() async {
    final metrics = MetricsService.instance;
    final answer = await HealthCoachService.tipOfTheDay(
      today: metrics.today,
      dailyGoal: metrics.dailyGoal,
      waterGoalLiters: metrics.profile.waterGoalLiters,
    );
    if (!mounted || answer.fromAi == false) return;
    setState(() => _answer = answer);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final answer = _answer;
    return RevealIn(
      index: 4,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: AppThemeRadius.medium,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.psychology_alt_rounded,
              color: scheme.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Coach de salud', style: theme.titleSmall),
                      if (answer.fromAi) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.tertiaryContainer,
                            borderRadius: AppThemeRadius.small,
                          ),
                          child: Text('IA', style: theme.labelSmall),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(answer.text, style: theme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
