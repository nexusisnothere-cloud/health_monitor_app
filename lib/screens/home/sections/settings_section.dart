import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../battery_optimization_service.dart';
import '../../../core/app_colors.dart';
import '../../../core/app_config.dart';
import '../../../core/motion.dart';
import '../../../models/user_profile.dart';
import '../../../state/settings_scope.dart';
import '../../../system_permission_service.dart';
import '../../../widgets/coach_api_key_field.dart';
import '../../../widgets/expressive_field.dart';
import '../../../widgets/glass_mode_switch.dart';
import '../../../widgets/google_fit_panel.dart';
import '../../../widgets/reminder_settings.dart';

/// Personalización visual, permisos de Android y cierre de sesión.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.profile,
    required this.onSignOut,
    this.onCheckUpdates,
  });

  final UserProfile profile;
  final VoidCallback onSignOut;

  /// Consulta manual de la ultima version publicada. Lo provee HomeModule.
  final Future<void> Function()? onCheckUpdates;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final theme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      children: [
        RevealIn(
          index: 0,
          child: SectionHeader(
            title: 'Personalización',
            subtitle: 'Colores, tema y Material You del dispositivo',
            icon: Icons.palette_rounded,
          ),
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          title: const Text('Color del sistema del dispositivo'),
          subtitle: const Text('Usa Material You cuando Android lo entregue'),
          value: settings.useSystemColor,
          onChanged: settings.onUseSystemColorChanged,
        ),
        SwitchListTile(
          title: const Text('Negro AMOLED'),
          value: settings.amoled,
          onChanged: settings.onAmoledChanged,
        ),
        const GlassModeSwitch(),
        const SizedBox(height: 8),
        Text('Tema', style: theme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
            ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
          ],
          selected: {settings.themeMode},
          onSelectionChanged: (value) =>
              settings.onThemeModeChanged(value.first),
        ),
        const SizedBox(height: 16),
        Text('Color de acento', style: theme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final color in AppColors.seedChoices)
              PressableScale(
                onTap: () => settings.onSeedColorChanged(color),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: settings.seedColor == color
                          ? Theme.of(context).colorScheme.onSurface
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        SectionHeader(
          title: 'Recordatorios',
          subtitle: 'Avisos diarios aunque la app esté cerrada',
          icon: Icons.notifications_active_rounded,
        ),
        const SizedBox(height: 8),
        const ReminderSettings(),
        const SizedBox(height: 24),
        const CoachApiKeyField(),
        const SizedBox(height: 24),
        SectionHeader(
          title: 'Salud conectada',
          subtitle: 'Importa pasos, calorías y sueño desde tu teléfono o reloj',
          icon: Icons.watch_rounded,
        ),
        const SizedBox(height: 8),
        const GoogleFitPanel(),
        const SizedBox(height: 24),
        SectionHeader(
          title: 'Actualizaciones',
          subtitle: 'Avisamos cuando hay una version nueva publicada',
          icon: Icons.system_update_rounded,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onCheckUpdates ?? () {},
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Buscar actualizaciones'),
        ),
        const SizedBox(height: 8),
        Text(_updateSourceLabel(), style: theme.bodyMedium),
        const SizedBox(height: 24),
        SectionHeader(
          title: 'Permisos y segundo plano',
          subtitle: 'Se piden con el administrador de permisos de Android',
          icon: Icons.security_rounded,
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed: () => SystemPermissionService.requestSensorPermissions(),
          child: const Text('Pedir actividad física y sensores'),
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed: SystemPermissionService.openSettings,
          child: const Text('Abrir administrador de permisos'),
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed:
              BatteryOptimizationService.requestIgnoreBatteryOptimizations,
          child: const Text('Batería: pasar a sin restricciones'),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: onSignOut, child: const Text('Cerrar sesión')),
        const SizedBox(height: 8),
        Text(
          'Al cerrar sesión los contadores vuelven a 0 y tendrás que '
          'registrarte de nuevo en este dispositivo.',
          style: theme.bodyMedium,
        ),
        const SizedBox(height: 24),
        const _AppInfoTile(),
      ],
    );
  }

  /// Explica de donde salen las versiones, segun la configuracion actual.
  String _updateSourceLabel() {
    if (AppConfig.githubConfigured) {
      return 'Las versiones se consultan en '
          '${AppConfig.githubOwner}/${AppConfig.githubRepo} (GitHub Releases).';
    }
    return 'Las versiones se consultan en Firestore '
        '(${AppConfig.updatesCollection}/${AppConfig.updatesDocId}). '
        'Para leerlas de GitHub, completa githubOwner y githubRepo en '
        'AppConfig.';
  }
}

/// Información de la app: lee la versión del paquete compilado
/// (pubspec.yaml, la misma que el tag de git) en lugar de hardcodearla.
class _AppInfoTile extends StatelessWidget {
  const _AppInfoTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;

    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final info = snapshot.data;
        final version = info == null
            ? '…'
            : '${info.version}+${info.buildNumber}';

        return Center(
          child: Column(
            children: [
              const Icon(Icons.health_and_safety_rounded, size: 28),
              const SizedBox(height: 6),
              Text('Vitals', style: theme.titleSmall),
              Text('Versión $version', style: theme.bodySmall),
            ],
          ),
        );
      },
    );
  }
}
