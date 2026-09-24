import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../core/units.dart';
import '../../../models/daily_metrics.dart';
import '../../../models/user_profile.dart';
import '../../../services/metrics_service.dart';
import '../../../widgets/expressive_field.dart';
import '../../../widgets/stat_tile.dart';

/// Sección de actividad física: pasos del día en tiempo real, progreso de
/// metas y configuración de la meta diaria, semanal y mensual.
// ============================================================
// CONTEXTO
// La pantalla de metas usa `_GoalCard` + `showDialog` + `updateGoals`.
// `_save` llamaba `Navigator.of(dialogContext).pop(value)` y luego
// `MetricsService.instance.updateGoals(...)`, que hace notifyListeners.
// El notify reconstruía toda la sección en el mismo frame en que el
// diálogo se desmontaba, y Flutter abortaba con:
//   '_dependents.isEmpty': is not true.
// SOLUCIÓN: salir del diálogo con el contexto PADRE (`context`) y
// actualizar las metas DESPUÉS de que el diálogo esté desmontado con
// `addPostFrameCallback`, usando además mounted antes de setState.
// ============================================================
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
    } else {
      // Sin seleccion (paso 1): abre por defecto la meta diaria.
      await _editDailyGoal(context);
    }
  }

  /// Abre un dialogo para editar **una sola** meta y la guarda enseguida.
  ///
  /// Usa [AlertDialog] en vez de una hoja con controladores creados dentro del
  /// builder: el sheet anterior rompia el arbol de dependencias de Flutter
  /// (`_dependents.isEmpty` en framework.dart) cuando el teclado se abria o
  /// `ActivitySection` se reconstruia tras guardar la meta.
  Future<void> _editGoal(
    BuildContext context, {
    required String title,
    required String subtitle,
    required int current,
    required int suggested,
    required Future<bool> Function(int value) onSave,
  }) {
    return showDialog<int>(
      context: context,
      builder: (dialogContext) => _GoalDialog(
        title: title,
        subtitle: subtitle,
        current: current,
        suggested: suggested,
        heightCm: widget.profile.estatura,
      ),
    ).then((value) {
      if (value == null || !context.mounted) return;
      // Capturar el messenger en este frame evita usar un contexto ya
      // desmontado despues del await del guardado.
      final messenger = ScaffoldMessenger.of(context);
      _persistGoal(messenger, onSave, value);
    });
  }

  void _persistGoal(
    ScaffoldMessengerState messenger,
    Future<bool> Function(int value) onSave,
    int value,
  ) async {
    // updateGoals nunca lanza: devuelve false solo si ni siquiera la copia
    // local pudo escribirse. La nube es mejor esfuerzo en segundo plano.
    // Se recibe el messenger ANTES del await porque el BuildContext de la
    // seccion puede desmontarse durante el guardado (de ahi venia el
    // '_dependents.isEmpty' de framework.dart al pulsar Guardar).
    final saved = await onSave(value);
    messenger.showSnackBar(
      SnackBar(
        content: Text(saved ? 'Meta guardada.' : 'No se pudo guardar la meta. Intenta de nuevo.'),
      ),
    );
  }
}

/// Dialogo para editar una meta de pasos.
///
/// Es un [StatefulWidget] con su propio [TextEditingController]: el controlador
/// vive y muere con el dialogo, asi nunca queda atado a un contexto ya
/// desmontado (eso era lo que disparaba `_dependents.isEmpty`).
class _GoalDialog extends StatefulWidget {
  const _GoalDialog({
    required this.title,
    required this.subtitle,
    required this.current,
    required this.suggested,
    required this.heightCm,
  });

  final String title;
  final String subtitle;
  final int current;
  final int suggested;
  final double heightCm;

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.current}',
  );
  String? _error;
  String _previewText = '';

  @override
  void initState() {
    super.initState();
    _previewText = _previewFor(_controller.text);
    _controller.addListener(_refreshPreview);
  }

  @override
  void dispose() {
    // Quitar el listener antes de desechar el controlador evita que un cambio
    // de texto tardío dispare setState durante el desmontaje (de ahí venía el
    // '_dependents.isEmpty' de framework.dart).
    try {
      _controller.removeListener(_refreshPreview);
    } catch (_) {}
    try {
      _controller.dispose();
    } catch (_) {}
    super.dispose();
  }

  void _refreshPreview() {
    if (!mounted) return;
    final next = _previewFor(_controller.text);
    if (next == _previewText) return;
    // setState directo y sincronizado con el cambio de texto: programarlo con
    // addPostFrameCallback dejaba el callback encolado y podia ejecutarse
    // durante el desmontaje del dialogo (de ahi venia el
    // '_dependents.isEmpty' de framework.dart al guardar o cerrar).
    setState(() => _previewText = next);
  }

  String _previewFor(String raw) {
    final parsed = parseGoalSteps(raw);
    if (parsed == null || parsed <= 0) {
      final exampleKm = DailyMetrics.distanceFor(
        steps: widget.suggested,
        heightCm: widget.heightCm,
      );
      return 'Ejemplo: ${widget.suggested} pasos ≈ ${exampleKm.toStringAsFixed(2)} km';
    }
    final previewKm = DailyMetrics.distanceFor(
      steps: parsed,
      heightCm: widget.heightCm,
    );
    return 'Equivale a ≈ ${previewKm.toStringAsFixed(2)} km caminados';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.subtitle, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          ExpressiveField(
            controller: _controller,
            label: 'Pasos objetivo',
            hint: 'Ej. ${widget.suggested}',
            icon: Icons.flag_rounded,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 8),
          Text(_previewText, style: theme.textTheme.bodyMedium),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(
                color: theme.colorScheme.error,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final value = parseGoalSteps(_controller.text);
            if (value == null || value <= 0) {
              setState(
                () => _error =
                    'Escribe un número de pasos mayor que 0 (ej. ${widget.suggested}).',
              );
              return;
            }
            Navigator.of(context).pop(value);
          },
          child: const Text('Guardar'),
        ),
      ],
    );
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
