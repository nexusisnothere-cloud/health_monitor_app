import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../models/user_profile.dart';
import '../../../services/metrics_service.dart';
import '../../../widgets/expressive_field.dart';
import '../../../widgets/stat_tile.dart';

/// Sección de actividad física: pasos del día en tiempo real, progreso de
/// metas y configuración de la meta diaria, semanal y mensual.
class ActivitySection extends StatefulWidget {
  const ActivitySection({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<ActivitySection> createState() => _ActivitySectionState();
}

class _ActivitySectionState extends State<ActivitySection> {
  @override
  Widget build(BuildContext context) {
    final metrics = MetricsService.instance;
    final accent = widget.profile.accent;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      children: [
        RevealIn(
          index: 0,
          child: SectionHeader(
            title: 'Tu actividad',
            subtitle: 'Pasos, distancia y calorías del día en tiempo real',
            icon: Icons.directions_walk_rounded,
          ),
        ),
        const SizedBox(height: 16),
        RevealIn(
          index: 1,
          child: Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.directions_walk_rounded,
                  label: 'Pasos de hoy',
                  value: metrics.today.steps,
                  color: accent,
                  progress: metrics.dailyGoal <= 0
                      ? 0
                      : metrics.today.steps / metrics.dailyGoal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  icon: Icons.timer_rounded,
                  label: 'Minutos activos',
                  value: metrics.today.activeMinutes,
                  suffix: ' min',
                  color: Colors.orange,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.straighten_rounded,
                label: 'Distancia',
                value: metrics.today.distanceKm,
                decimals: 2,
                suffix: ' km',
                color: Colors.teal,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                icon: Icons.local_fire_department_rounded,
                label: 'Calorías',
                value: metrics.today.calories,
                color: Colors.deepOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        RevealIn(
          index: 2,
          child: SectionHeader(
            title: 'Tus Metas Configuradas',
            subtitle: 'Ajusta cuántos pasos quieres cumplir',
            icon: Icons.flag_rounded,
          ),
        ),
        const SizedBox(height: 12),
        _GoalCard(
          title: 'Meta diaria',
          current: metrics.dailyGoal,
          progress: metrics.today.steps,
          accent: accent,
          onEdit: () => _editGoals(context),
        ),
        const SizedBox(height: 12),
        _GoalCard(
          title: 'Meta semanal',
          current: metrics.weeklyGoal,
          progress: metrics.weeklySteps,
          accent: accent,
          onEdit: () => _editGoals(context),
        ),
        const SizedBox(height: 12),
        _GoalCard(
          title: 'Meta mensual',
          current: metrics.monthlyGoal,
          progress: metrics.monthlySteps,
          accent: accent,
          onEdit: () => _editGoals(context),
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: () => _editGoals(context),
          icon: const Icon(Icons.edit_rounded),
          label: const Text('Configurar mis metas'),
        ),
      ],
    );
  }

  Future<void> _editGoals(BuildContext context) async {
    final metrics = MetricsService.instance;
    final daily = await _askSteps(context, 'Meta diaria', metrics.dailyGoal);
    if (daily == null) return;
    if (!context.mounted) return;
    final weekly = await _askSteps(context, 'Meta semanal', metrics.weeklyGoal);
    if (weekly == null) return;
    if (!context.mounted) return;
    final monthly = await _askSteps(
      context,
      'Meta mensual',
      metrics.monthlyGoal,
    );
    if (monthly == null) return;
    await metrics.updateGoals(
      dailyGoal: daily,
      weeklyGoal: weekly,
      monthlyGoal: monthly,
    );
  }

  Future<int?> _askSteps(
    BuildContext context,
    String title,
    int current,
  ) async {
    final controller = TextEditingController(text: '$current');
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 8,
          bottom: 24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 12),
            ExpressiveField(
              controller: controller,
              label: 'Cantidad de pasos',
              icon: Icons.flag_rounded,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(controller.text.trim());
                Navigator.of(sheetContext).pop(value);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.title,
    required this.current,
    required this.progress,
    required this.accent,
    required this.onEdit,
  });

  final String title;
  final int current;
  final int progress;
  final Color accent;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final ratio = current <= 0 ? 0.0 : (progress / current).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppThemeRadius.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: theme.titleMedium)),
              Text('$current pasos', style: theme.labelLarge),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded),
                tooltip: 'Editar $title',
              ),
            ],
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: ratio),
            duration: Motion.extraLong,
            curve: Motion.emphasizedDecelerate,
            builder: (context, animated, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: animated,
                minHeight: 10,
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Llevas $progress de $current', style: theme.bodyMedium),
        ],
      ),
    );
  }
}
