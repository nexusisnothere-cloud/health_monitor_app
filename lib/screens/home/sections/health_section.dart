import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/app_colors.dart';
import '../../../core/motion.dart';
import '../../../exercise_routine_service.dart';
import '../../../menstrual_cycle_service.dart';
import '../../../models/user_profile.dart';
import '../../../services/cycle_repository.dart';
import '../../../services/metrics_service.dart';
import '../../../widgets/expressive_field.dart';

/// Sección de salud: rutinas según edad, padecimiento, estatura y género.
/// Las mujeres ven el calendario menstrual; las personas de 50+ ven
/// cuidados de adulto mayor (sin importar el género).
class HealthSection extends StatefulWidget {
  const HealthSection({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<HealthSection> createState() => _HealthSectionState();
}

class _HealthSectionState extends State<HealthSection> {
  SeniorActivityAnalysis? _analysis;
  bool _loadingAnalysis = false;

  @override
  void initState() {
    super.initState();
    CycleRepository.instance.addListener(_onChanged);
    CycleRepository.instance.load();
    if (widget.profile.isSenior) {
      _loadSenior();
    }
  }

  @override
  void dispose() {
    CycleRepository.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadSenior() async {
    setState(() => _loadingAnalysis = true);
    final analysis = await ExerciseRoutineService.analyzeSeniorFromPostgres();
    if (!mounted) return;
    setState(() {
      _analysis = analysis;
      _loadingAnalysis = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final panels = ExerciseRoutineService.buildPanels(
      edad: profile.edad,
      condicionCronica: profile.condicionCronica,
      estaturaCm: profile.estatura,
      genero: profile.genero,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      children: [
        RevealIn(
          index: 0,
          child: SectionHeader(
            title: 'Bienestar general',
            subtitle: 'Rutinas y recomendaciones hechas a tu perfil',
            icon: Icons.health_and_safety_rounded,
          ),
        ),
        const SizedBox(height: 16),
        if (profile.isFemale) ...[
          const _CycleCard(),
          const SizedBox(height: 20),
        ],
        if (profile.isSenior) ...[
          _SeniorCard(analysis: _analysis, loading: _loadingAnalysis),
          const SizedBox(height: 20),
        ],
        const _HydrationCard(),
        const SizedBox(height: 20),
        RevealIn(
          index: 2,
          child: SectionHeader(
            title: 'Rutinas de ejercicio',
            subtitle:
                'Según edad, padecimiento crónico, estatura y género',
            icon: Icons.fitness_center_rounded,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < panels.length; i++)
          RevealIn(index: 3 + i, child: _RoutineCard(panel: panels[i])),
        const SizedBox(height: 8),
        Text(
          ExerciseRoutineService.medicalDisclaimer,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.panel});

  final RoutinePanel panel;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(panel.icon, color: panel.color),
              const SizedBox(width: 8),
              Expanded(child: Text(panel.title, style: theme.titleMedium)),
              Text(panel.duration, style: theme.labelLarge),
            ],
          ),
          const SizedBox(height: 4),
          Text(panel.subtitle, style: theme.bodyMedium),
          const SizedBox(height: 8),
          for (final exercise in panel.exercises)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• $exercise', style: theme.bodyMedium),
            ),
        ],
      ),
    );
  }
}

class _SeniorCard extends StatelessWidget {
  const _SeniorCard({required this.analysis, required this.loading});

  final SeniorActivityAnalysis? analysis;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.seniorAccent.withValues(alpha: 0.12),
        borderRadius: AppThemeRadius.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cuidados de adulto mayor (50+)', style: theme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Recomendaciones para hombres y mujeres. Si hay datos en '
            'PostgreSQL (Firebase Data Connect), se formula un análisis '
            'con tu historial.',
            style: theme.bodyMedium,
          ),
          const SizedBox(height: 12),
          if (loading) const LinearProgressIndicator(),
          if (analysis != null && analysis!.available)
            for (final finding in analysis!.findings)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• $finding', style: theme.bodyMedium),
              )
          else if (!loading)
            Text(
              'Aún no hay muestras en PostgreSQL. Tus contadores siguen en '
              'cero hasta que camines y se sincronicen.',
              style: theme.bodyMedium,
            ),
          const SizedBox(height: 12),
          for (final tip in ExerciseRoutineService.seniorCareTips)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(tip.icon, color: scheme.primary),
              title: Text(tip.title),
              subtitle: Text(tip.description),
            ),
        ],
      ),
    );
  }
}

class _HydrationCard extends StatefulWidget {
  const _HydrationCard();

  @override
  State<_HydrationCard> createState() => _HydrationCardState();
}

class _HydrationCardState extends State<_HydrationCard> {
  final _custom = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    MetricsService.instance.addListener(_onChanged);
  }

  @override
  void dispose() {
    MetricsService.instance.removeListener(_onChanged);
    _custom.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _add(double liters) async {
    if (_busy) return;
    setState(() => _busy = true);
    await MetricsService.instance.addWater(liters);
    if (!mounted) return;
    setState(() => _busy = false);
  }

  /// Suma una cantidad escrita por la persona usuaria, aceptando ml o litros.
  ///
  /// Si el número es 1000 o más se interpreta como mililitros; si es menor se
  /// toma como litros (así "250" son 250 ml y "1.5" son 1.5 L).
  Future<void> _addCustom() async {
    final raw = _custom.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed <= 0) {
      _notify('Escribe una cantidad válida, por ejemplo 250 ml o 1.5 L.');
      return;
    }
    final liters = parsed >= 1000 ? parsed / 1000 : parsed;
    _custom.clear();
    await _add(liters);
    _notify('Sumaste ${_format(liters)} de agua.');
  }

  void _notify(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  String _format(double liters) {
    final ml = (liters * 1000).round();
    return ml >= 1000
        ? '${liters.toStringAsFixed(2)} L'
        : '$ml ml';
  }

  @override
  Widget build(BuildContext context) {
    final metrics = MetricsService.instance;
    final profile = metrics.profile;
    final goal = profile.waterGoalLiters <= 0 ? 2.0 : profile.waterGoalLiters;
    final drank = metrics.today.waterLiters;
    final ratio = (drank / goal).clamp(0.0, 1.0);
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Hidratación',
          subtitle: 'Suma el agua que tomas durante el día',
          icon: Icons.water_drop_rounded,
        ),
        const SizedBox(height: 12),
        Container(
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
                  Expanded(
                    child: Text('Llevas hoy', style: theme.titleMedium),
                  ),
                  Text(
                    '${_format(drank)} / ${goal.toStringAsFixed(1)} L',
                    style: theme.labelLarge,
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
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.lightBlue,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                ratio >= 1
                    ? '¡Meta de hidratación cumplida!'
                    : 'Te faltan ${_format(goal - drank)} para tu meta.',
                style: theme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : () => _add(0.25),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('250 ml'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : () => _add(0.5),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('500 ml'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : () => _add(1),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('1 L'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ExpressiveField(
                controller: _custom,
                label: 'Otra cantidad',
                hint: 'Ej. 250 (ml) o 1.5 (L)',
                icon: Icons.local_drink_rounded,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : _addCustom,
                      child: const Text('Sumar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CycleCard extends StatelessWidget {
  const _CycleCard();

  @override
  Widget build(BuildContext context) {
    final repo = CycleRepository.instance;
    final stats = repo.stats();
    final theme = Theme.of(context).textTheme;
    final focused = DateTime.now();
    final phaseTips = MenstrualCycleService.tipsForPhase(stats.currentPhase);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Calendario del periodo',
          subtitle: stats.hasData
              ? 'Fase ${stats.currentPhase.label} · día ${stats.dayOfCycle}'
              : 'Registra tu periodo para estimar el próximo ciclo',
          icon: Icons.calendar_month_rounded,
        ),
        const SizedBox(height: 12),
        TableCalendar<PeriodLog>(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2032, 12, 31),
          focusedDay: focused,
          calendarFormat: CalendarFormat.month,
          headerStyle: const HeaderStyle(formatButtonVisible: false),
          calendarBuilders: CalendarBuilders(
            defaultBuilder: (context, day, focusedDay) {
              final inPeriod = stats.predictedPeriods.any(
                (range) => range.covers(day),
              );
              if (!inPeriod) return null;
              return Container(
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.femaleAccent.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(child: Text('${day.day}')),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            FilledButton.tonal(
              onPressed: repo.hasOpenPeriod ? null : repo.startToday,
              child: const Text('Hoy inició mi periodo'),
            ),
            FilledButton.tonal(
              onPressed: repo.hasOpenPeriod ? repo.endToday : null,
              child: const Text('Hoy terminó'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          MenstrualCycleService.medicalDisclaimer,
          style: theme.bodyMedium,
        ),
        const SizedBox(height: 12),
        Text('Recomendaciones de salud', style: theme.titleMedium),
        const SizedBox(height: 8),
        for (final tip in phaseTips)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('${tip.title}: ${tip.description}', style: theme.bodyMedium),
          ),
        for (final tip in MenstrualCycleService.generalWellness)
          Text('• $tip', style: theme.bodyMedium),
      ],
    );
  }
}
