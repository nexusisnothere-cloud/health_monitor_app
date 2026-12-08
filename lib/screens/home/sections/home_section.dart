import 'package:material_ui/material_ui.dart';

import '../../../core/motion.dart';
import '../../../models/user_profile.dart';
import '../../../services/metrics_service.dart';
import '../../../state/settings_scope.dart';
import '../../../widgets/coach_card.dart';
import '../../../widgets/expressive_field.dart';
import '../../../widgets/glass_surface.dart';
import '../../../widgets/stat_tile.dart';

class HomeSection extends StatelessWidget {
  const HomeSection({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final metrics = MetricsService.instance;
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final accent = profile.accent;
    final glass = SettingsScope.maybeOf(context)?.glassMode ?? false;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      children: [
        RevealIn(
          index: 0,
          child: Text('Tu salud, en una mirada', style: theme.displaySmall),
        ),
        const SizedBox(height: 6),
        RevealIn(
          index: 1,
          child: Text(
            'Hola, ${profile.displayName}. '
            '${profile.isSenior ? 'Cuidados de adulto mayor activos. ' : ''}'
            '${profile.isFemale ? 'Seguimiento del ciclo activo.' : ''}',
            style: theme.bodyMedium,
          ),
        ),
        const SizedBox(height: 20),
        RevealIn(
          index: 2,
          child: _ProgressCard(
            steps: metrics.today.steps,
            goal: metrics.dailyGoal,
            accent: accent,
            glass: glass,
          ),
        ),
        const SizedBox(height: 16),
        RevealIn(
          index: 3,
          child: Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.directions_walk_rounded,
                  label: 'Pasos hoy',
                  value: metrics.today.steps,
                  color: accent,
                  caption: 'Meta: ${metrics.dailyGoal}',
                  glass: glass,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Calorías',
                  value: metrics.today.calories,
                  color: Colors.deepOrange,
                  caption: 'Estimadas',
                  glass: glass,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const CoachCard(),
        const SizedBox(height: 12),
        RevealIn(
          index: 4,
          child: Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.straighten_rounded,
                  label: 'Distancia',
                  value: metrics.today.distanceKm,
                  decimals: 2,
                  suffix: ' km',
                  color: scheme.tertiary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  icon: Icons.water_drop_rounded,
                  label: 'Agua',
                  value: metrics.today.waterLiters,
                  decimals: 2,
                  suffix: ' L',
                  color: Colors.lightBlue,
                  caption:
                      'Meta: ${profile.waterGoalLiters.toStringAsFixed(1)} L',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        RevealIn(
          index: 5,
          child: SectionHeader(
            title: 'Esta semana',
            subtitle: 'Tu avance acumulado de los últimos 7 días',
            icon: Icons.insights_rounded,
          ),
        ),
        const SizedBox(height: 12),
        RevealIn(
          index: 6,
          child: Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.calendar_view_week_rounded,
                  label: 'Pasos semanales',
                  value: metrics.weeklySteps,
                  color: accent,
                  caption: 'Meta: ${metrics.weeklyGoal}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  icon: Icons.calendar_month_rounded,
                  label: 'Pasos mensuales',
                  value: metrics.monthlySteps,
                  color: scheme.primary,
                  caption: 'Meta: ${metrics.monthlyGoal}',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.steps,
    required this.goal,
    required this.accent,
    this.glass = false,
  });

  final int steps;
  final int goal;
  final Color accent;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final progress = goal <= 0 ? 0.0 : (steps / goal).clamp(0.0, 1.0);

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      borderRadius: AppThemeRadius.large,
      color: scheme.primaryContainer,
      forceGlass: glass || glassModeOn(context),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress),
                duration: Motion.extraLong,
                curve: Motion.emphasizedDecelerate,
                builder: (context, animated, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: CircularProgressIndicator(
                        value: animated,
                        strokeWidth: 10,
                        backgroundColor: scheme.surface.withValues(alpha: 0.6),
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                    AnimatedCount(
                      (progress * 100).round(),
                      suffix: '%',
                      style: theme.titleLarge,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Meta diaria', style: theme.labelLarge),
                const SizedBox(height: 4),
                AnimatedCount(steps, style: theme.headlineSmall),
                Text('de $goal pasos', style: theme.bodyMedium),
                const SizedBox(height: 8),
                Text(
                  progress >= 1
                      ? '¡Meta cumplida! Enhorabuena.'
                      : 'Cada paso cuenta para tu salud.',
                  style: theme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}