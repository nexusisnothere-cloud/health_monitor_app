import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../core/sleep_performance.dart';
import '../../../health_data_service.dart';
import '../../../models/user_profile.dart';
import '../../../services/sensor_calibration.dart';
import '../../../services/sleep_repository.dart';
import '../../../sleep_service.dart';
import '../../../widgets/expressive_field.dart';

/// Monitor de sueño: horas dormidas, fases del sueño, síntomas según las
/// horas descansadas y calibración del sensor para medir el descanso.
class SleepSection extends StatefulWidget {
  const SleepSection({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<SleepSection> createState() => _SleepSectionState();
}

class _SleepSectionState extends State<SleepSection> {
  final SleepRepository _repository = SleepRepository.instance;

  /// `true` mientras se importan datos de Google Fit / Apple Health.
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_onChanged);
    _repository.load();
  }

  @override
  void dispose() {
    _repository.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  /// Importa pasos, calorías, sueño y distancia desde Google Fit /
  /// Apple Health para reforzar las métricas de la app.
  Future<void> _syncGoogleFit() async {
    if (_syncing) return;
    setState(() => _syncing = true);

    final messenger = ScaffoldMessenger.of(context);
    try {
      await HealthDataService.syncFromGoogleFit();
      await _repository.load();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Datos de Google Fit sincronizados correctamente.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo sincronizar: $error')),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.profile.accent;
    final lastNight = _repository.lastNight;
    final symptoms = _repository.symptoms;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      children: [
        RevealIn(
          index: 0,
          child: SectionHeader(
            title: 'Monitor de Sueño',
            subtitle: 'Cuánto y cómo dormiste, con síntomas según tus horas',
            icon: Icons.nightlight_round,
          ),
        ),
        const SizedBox(height: 16),
        if (lastNight == null)
          _EmptyNightCard(onRegister: () => _openLogSheet(context))
        else
          RevealIn(
            index: 1,
            child: _LastNightCard(
              log: lastNight,
              goalMinutes: widget.profile.sleepGoalMinutes,
              accent: accent,
            ),
          ),
        const SizedBox(height: 20),
        RevealIn(
          index: 2,
          child: SectionHeader(
            title: 'Medidores de Calidad del Sueño',
            subtitle: lastNight == null
                ? 'Aún no hay registros: tus medidores están en cero'
                : 'Fases de la última noche',
            icon: Icons.bar_chart_rounded,
          ),
        ),
        const SizedBox(height: 12),
        SleepStageMeters(log: lastNight),
        const SizedBox(height: 20),
        if (symptoms != null) ...[
          RevealIn(index: 3, child: SymptomPanel(symptoms: symptoms)),
          const SizedBox(height: 20),
        ],
        RevealIn(
          index: 4,
          child: SensorCalibrationCard(
            calibration: _repository.calibration,
            onCalibrate: _repository.calibrate,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _openLogSheet(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Registrar sueño'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: _repository.calibrate,
                icon: const Icon(Icons.sensors_rounded),
                label: const Text('Calibrar'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.tonalIcon(
            onPressed: _syncing ? null : _syncGoogleFit,
            icon: _syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
            label: Text(
              _syncing
                  ? 'Sincronizando con Google Fit…'
                  : 'Sincronizar con Google Fit',
            ),
          ),
        ),
        const SizedBox(height: 24),
        RevealIn(
          index: 5,
          child: SectionHeader(
            title: 'Recomendaciones para dormir mejor',
            subtitle: 'Hábitos con evidencia para un descanso reparador',
            icon: Icons.lightbulb_rounded,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < SleepService.sleepTips.length; i++)
          RevealIn(
            index: 6 + i,
            child: _TipTile(
              title: SleepService.sleepTips[i].title,
              description: SleepService.sleepTips[i].description,
              icon: SleepService.sleepTips[i].icon,
              category: SleepService.sleepTips[i].category,
            ),
          ),
      ],
    );
  }

  Future<void> _openLogSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _SleepLogSheet(
        onSaved: (log) async {
          await _repository.save(log);
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
        },
      ),
    );
  }
}

/// Tarjeta cuando aún no hay registros de sueño (contadores en cero).
class _EmptyNightCard extends StatelessWidget {
  const _EmptyNightCard({required this.onRegister});

  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppThemeRadius.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sin registros todavía', style: theme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Tus horas de sueño empiezan en 0. Registra tu primera noche o '
            'calibra el sensor para que la app detecte el descanso.',
            style: theme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Text('0 h dormidas', style: theme.headlineSmall),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: onRegister,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Registrar mi primera noche'),
          ),
        ],
      ),
    );
  }
}

/// Resumen de la última noche con horas, eficiencia y puntaje.
class _LastNightCard extends StatelessWidget {
  const _LastNightCard({
    required this.log,
    required this.goalMinutes,
    required this.accent,
  });

  final SleepLog log;
  final int goalMinutes;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final progress = goalMinutes <= 0
        ? 0.0
        : (log.totalMinutes / goalMinutes).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: AppThemeRadius.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(log.quality.icon, color: log.quality.color),
              const SizedBox(width: 8),
              Text(log.quality.label, style: theme.titleMedium),
              const Spacer(),
              AnimatedCount(
                log.totalHours,
                decimals: 1,
                suffix: ' h',
                style: theme.headlineSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(log.quality.description, style: theme.bodyMedium),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: Motion.extraLong,
            curve: Motion.emphasizedDecelerate,
            builder: (context, animated, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: animated,
                minHeight: 10,
                backgroundColor: scheme.surface.withValues(alpha: 0.6),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Eficiencia ${log.efficiencyPercent.toStringAsFixed(0)}% · '
            'Puntaje ${log.score}/100 · Meta '
            '${(goalMinutes / 60).toStringAsFixed(1)} h',
            style: theme.bodyMedium,
          ),
          const SizedBox(height: 12),
          SleepPerformanceBadge(
            performance: evaluateSleepPerformance(log.totalHours),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de un consejo de sueño.
class _TipTile extends StatelessWidget {
  const _TipTile({
    required this.title,
    required this.description,
    required this.icon,
    required this.category,
  });

  final String title;
  final String description;
  final IconData icon;
  final String category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppThemeRadius.medium,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: AppThemeRadius.small,
            ),
            child: Icon(icon, size: 20, color: scheme.onSecondaryContainer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category.toUpperCase(), style: theme.labelLarge),
                const SizedBox(height: 4),
                Text(title, style: theme.titleMedium),
                const SizedBox(height: 4),
                Text(description, style: theme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Barras animadas de las fases del sueño. En cero si no hay registro.
class SleepStageMeters extends StatelessWidget {
  const SleepStageMeters({super.key, required this.log});

  final SleepLog? log;

  @override
  Widget build(BuildContext context) {
    final deep = log?.deepMinutes ?? 0;
    final light = log?.lightMinutes ?? 0;
    final rem = log?.remMinutes ?? 0;
    final awake = log?.awakeMinutes ?? 0;
    final total = (deep + light + rem + awake).clamp(1, 100000);
    return Column(
      children: [
        _StageBar(
          label: 'Profundo',
          minutes: deep,
          total: total,
          color: const Color(0xFF00695C),
        ),
        _StageBar(
          label: 'Ligero',
          minutes: light,
          total: total,
          color: const Color(0xFF4DB6AC),
        ),
        _StageBar(
          label: 'REM',
          minutes: rem,
          total: total,
          color: const Color(0xFF5C6BC0),
        ),
        _StageBar(
          label: 'Despierto',
          minutes: awake,
          total: total,
          color: const Color(0xFFBDBDBD),
        ),
      ],
    );
  }
}

class _StageBar extends StatelessWidget {
  const _StageBar({
    required this.label,
    required this.minutes,
    required this.total,
    required this.color,
  });

  final String label;
  final int minutes;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final ratio = (minutes / total).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.labelLarge)),
              Text('$minutes min', style: theme.bodyMedium),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: ratio),
              duration: Motion.extraLong,
              curve: Motion.emphasizedDecelerate,
              builder: (context, animated, _) => LinearProgressIndicator(
                value: animated,
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SymptomPanel extends StatelessWidget {
  const SymptomPanel({super.key, required this.symptoms});

  final SleepSymptoms symptoms;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppThemeRadius.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SleepPerformanceBadge(performance: symptoms.performance),
          const SizedBox(height: 8),
          Text(symptoms.headline, style: theme.titleMedium),
          const SizedBox(height: 4),
          Text(symptoms.explanation, style: theme.bodyMedium),
          const SizedBox(height: 8),
          for (final item in symptoms.symptoms)
            Text('• $item', style: theme.bodyMedium),
          const SizedBox(height: 8),
          Text('Qué puedes hacer', style: theme.titleMedium),
          for (final item in symptoms.recommendations)
            Text('• $item', style: theme.bodyMedium),
        ],
      ),
    );
  }
}

/// Indicador del rendimiento del descanso: Bajo, Regular, Bien o Excelente,
/// calculado con las horas dormidas (7-9 h = Excelente, 6-7 h = Bueno,
/// 5-6 h = Regular, menos de 5 h = Bajo).
class SleepPerformanceBadge extends StatelessWidget {
  const SleepPerformanceBadge({super.key, required this.performance});

  final SleepPerformance performance;

  IconData get _icon => switch (performance) {
    SleepPerformance.excellent => Icons.emoji_events_rounded,
    SleepPerformance.good => Icons.thumb_up_rounded,
    SleepPerformance.fair => Icons.trending_flat_rounded,
    SleepPerformance.poor => Icons.trending_down_rounded,
  };

  Color _color(ColorScheme scheme) => switch (performance) {
    SleepPerformance.excellent => scheme.primary,
    SleepPerformance.good => scheme.tertiary,
    SleepPerformance.fair => scheme.secondary,
    SleepPerformance.poor => scheme.error,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final color = _color(scheme);
    final healthy = performance.isHealthy;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppThemeRadius.small,
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(
            'Rendimiento del sueño: ${performance.label}',
            style: theme.labelLarge?.copyWith(color: color),
          ),
          if (healthy) ...[
            const SizedBox(width: 8),
            Icon(Icons.check_circle_rounded, size: 16, color: color),
          ],
        ],
      ),
    );
  }
}

class SensorCalibrationCard extends StatelessWidget {
  const SensorCalibrationCard({
    super.key,
    required this.calibration,
    required this.onCalibrate,
  });

  final SensorCalibration calibration;
  final VoidCallback onCalibrate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppThemeRadius.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Calibración del sensor de sueño', style: theme.titleMedium),
          const SizedBox(height: 6),
          Text(calibration.description, style: theme.bodyMedium),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: onCalibrate,
            icon: const Icon(Icons.sensors_rounded),
            label: const Text('Calibrar ahora'),
          ),
        ],
      ),
    );
  }
}

class _SleepLogSheet extends StatefulWidget {
  const _SleepLogSheet({required this.onSaved});

  final Future<void> Function(SleepLog log) onSaved;

  @override
  State<_SleepLogSheet> createState() => _SleepLogSheetState();
}

class _SleepLogSheetState extends State<_SleepLogSheet> {
  TimeOfDay _bed = const TimeOfDay(hour: 23, minute: 0);
  TimeOfDay _wake = const TimeOfDay(hour: 7, minute: 0);
  SleepQuality _quality = SleepQuality.bueno;
  final _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  /// Construye la noche con la fecha correcta para cada hora.
  ///
  /// La hora de despertar es la última vez que el reloj pasó por esa hora y la
  /// de acostarse es la ocurrencia anterior a ese despertar. Antes se asignaba
  /// siempre el día anterior a la hora de acostarse, así que un descanso de
  /// 01:00 a 05:00 (4 h) se contaba como 28 h y la app pensaba que el usuario
  /// había dormido un día completo.
  ({DateTime bed, DateTime wake}) _night() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final wake = today.add(
      Duration(hours: _wake.hour, minutes: _wake.minute),
    );
    final bedSameDay = today.add(
      Duration(hours: _bed.hour, minutes: _bed.minute),
    );
    // Si la hora de acostarse es más tarde que la de despertar (por ejemplo
    // 23:00 → 07:00), la noche empezó el día anterior. Si es más temprana
    // (por ejemplo 01:00 → 05:00) ambas horas son del mismo día.
    final bed = bedSameDay.isAfter(wake)
        ? bedSameDay.subtract(const Duration(days: 1))
        : bedSameDay;
    return (bed: bed, wake: wake);
  }

  /// Duración real de la noche que se va a guardar.
  Duration get _duration => _night().wake.difference(_night().bed);

  /// Mensaje de error si el rango de horas no es un descanso válido.
  String? get _rangeError {
    final minutes = _duration.inMinutes;
    if (minutes <= 0) {
      return 'La hora de despertar debe ser distinta a la de acostarte.';
    }
    if (minutes > 16 * 60) {
      return 'Ese rango supera las 16 horas. Revisa las horas: si dormiste '
          'de 01:00 a 05:00, deja las dos horas del mismo día.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: 24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Registrar sueño',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          ListTile(
            title: const Text('Hora de acostarte'),
            trailing: Text(_bed.format(context)),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: _bed,
              );
              if (picked != null) setState(() => _bed = picked);
            },
          ),
          ListTile(
            title: const Text('Hora de despertar'),
            trailing: Text(_wake.format(context)),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: _wake,
              );
              if (picked != null) setState(() => _wake = picked);
            },
          ),
          DropdownButtonFormField<SleepQuality>(
            initialValue: _quality,
            items: [
              for (final item in SleepQuality.values)
                DropdownMenuItem(value: item, child: Text(item.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _quality = value);
            },
          ),
          const SizedBox(height: 8),
          ExpressiveField(
            controller: _notes,
            label: 'Notas',
            icon: Icons.notes_rounded,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final error = _rangeError;
              if (error != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error)),
                );
                return;
              }
              final night = _night();
              final log = SleepLog.fromHours(
                date: DateTime.now(),
                bedTime: night.bed,
                wakeTime: night.wake,
                quality: _quality,
                notes: _notes.text.trim(),
              );
              await widget.onSaved(log);
            },
            child: const Text('Guardar noche'),
          ),
        ],
      ),
    );
  }
}
