import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../models/daily_metrics.dart';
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
          heightCm: widget.profile.estatura,
          accent: accent,
          onEdit: () => _editDailyGoal(context),
        ),
        const SizedBox(height: 12),
        _GoalCard(
          title: 'Meta semanal',
          current: metrics.weeklyGoal,
          progress: metrics.weeklySteps,
          heightCm: widget.profile.estatura,
          accent: accent,
          onEdit: () => _editWeeklyGoal(context),
        ),
        const SizedBox(height: 12),
        _GoalCard(
          title: 'Meta mensual',
          current: metrics.monthlyGoal,
          progress: metrics.monthlySteps,
          heightCm: widget.profile.estatura,
          accent: accent,
          onEdit: () => _editMonthlyGoal(context),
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

  Future<void> _editDailyGoal(BuildContext context) {
    final metrics = MetricsService.instance;
    return _editGoal(
      context,
      title: 'Meta diaria de pasos',
      subtitle: 'Cuántos pasos quieres caminar hoy.',
      current: metrics.dailyGoal,
      suggested: 8000,
      onSave: (value) => metrics.updateGoals(dailyGoal: value),
    );
  }

  Future<void> _editWeeklyGoal(BuildContext context) {
    final metrics = MetricsService.instance;
    return _editGoal(
      context,
      title: 'Meta semanal de pasos',
      subtitle: 'Cuántos pasos quieres acumular en los últimos 7 días.',
      current: metrics.weeklyGoal,
      suggested: 50000,
      onSave: (value) => metrics.updateGoals(weeklyGoal: value),
    );
  }

  Future<void> _editMonthlyGoal(BuildContext context) {
    final metrics = MetricsService.instance;
    return _editGoal(
      context,
      title: 'Meta mensual de pasos',
      subtitle: 'Cuántos pasos quieres acumular en los últimos 30 días.',
      current: metrics.monthlyGoal,
      suggested: 200000,
      onSave: (value) => metrics.updateGoals(monthlyGoal: value),
    );
  }

  /// Selector rápido: elige cuál de las tres metas quieres ajustar.
  Future<void> _editGoals(BuildContext context) async {
    final metrics = MetricsService.instance;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Text(
              '¿Qué meta quieres ajustar?',
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.today_rounded),
              title: const Text('Meta diaria'),
              subtitle: Text('${metrics.dailyGoal} pasos'),
              onTap: () => Navigator.of(sheetContext).pop('daily'),
            ),
            ListTile(
              leading: const Icon(Icons.date_range_rounded),
              title: const Text('Meta semanal'),
              subtitle: Text('${metrics.weeklyGoal} pasos'),
              onTap: () => Navigator.of(sheetContext).pop('weekly'),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_rounded),
              title: const Text('Meta mensual'),
              subtitle: Text('${metrics.monthlyGoal} pasos'),
              onTap: () => Navigator.of(sheetContext).pop('monthly'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'daily') {
      await _editDailyGoal(context);
    } else if (choice == 'weekly') {
      await _editWeeklyGoal(context);
    } else if (choice == 'monthly') {
      await _editMonthlyGoal(context);
    }
  }

  /// Abre una hoja para editar **una sola** meta y la guarda enseguida.
  ///
  /// Antes se encadenaban tres hojas seguidas y cancelar cualquiera descartaba
  /// las demás metas sin avisar; ahora cada meta se guarda por separado y una
  /// entrada inválida muestra un mensaje en lugar de cerrarse en silencio.
  Future<void> _editGoal(
    BuildContext context, {
    required String title,
    required String subtitle,
    required int current,
    required int suggested,
    required Future<void> Function(int value) onSave,
  }) async {
    final controller = TextEditingController(text: '$current');
    final heightCm = widget.profile.estatura;
    String? error;

    final value = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final theme = Theme.of(sheetContext);
          final typed = int.tryParse(controller.text.trim());
          final previewKm = (typed == null || typed <= 0)
              ? null
              : DailyMetrics.distanceFor(steps: typed, heightCm: heightCm);
          final exampleKm = DailyMetrics.distanceFor(
            steps: suggested,
            heightCm: heightCm,
          );
          return Padding(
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
                Text(title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(subtitle, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                ExpressiveField(
                  controller: controller,
                  label: 'Pasos objetivo',
                  hint: 'Ej. $suggested',
                  icon: Icons.flag_rounded,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                Text(
                  previewKm == null
                      ? 'Ejemplo: $suggested pasos ≈ '
                            '${exampleKm.toStringAsFixed(2)} km'
                      : 'Equivale a ≈ ${previewKm.toStringAsFixed(2)} km '
                            'caminados',
                  style: theme.textTheme.bodyMedium,
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    final parsed = int.tryParse(controller.text.trim());
                    if (parsed == null || parsed <= 0) {
                      setSheetState(
                        () => error =
                            'Escribe un número de pasos mayor que 0 '
                            '(ej. $suggested).',
                      );
                      return;
                    }
                    Navigator.of(sheetContext).pop(parsed);
                  },
                  child: const Text('Guardar'),
                ),
              ],
            ),
          );
        },
      ),
    );
    controller.dispose();
    if (value == null) return;
    await onSave(value);
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.title,
    required this.current,
    required this.progress,
    required this.heightCm,
    required this.accent,
    required this.onEdit,
  });

  final String title;
  final int current;
  final int progress;
  final double heightCm;
  final Color accent;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final ratio = current <= 0 ? 0.0 : (progress / current).clamp(0.0, 1.0);
    final goalKm = DailyMetrics.distanceFor(
      steps: current,
      heightCm: heightCm,
    );
    final doneKm = DailyMetrics.distanceFor(
      steps: progress,
      heightCm: heightCm,
    );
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
              Text(
                '$current pasos · ${goalKm.toStringAsFixed(1)} km',
                style: theme.labelLarge,
              ),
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
          Text(
            'Llevas $progress de $current pasos '
            '(${doneKm.toStringAsFixed(2)} km de ${goalKm.toStringAsFixed(2)} km)',
            style: theme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
