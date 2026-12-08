import 'package:material_ui/material_ui.dart';

import '../health_data_service.dart';
import '../services/google_fit_service.dart';
import 'expressive_field.dart';

/// Panel para conectar la app con Google Fit / Health Connect (Android) o
/// Apple Health (iOS): pide permisos, importa los últimos 7 días de pasos,
/// calorías, distancia, agua y sueño, y muestra el resultado al usuario.
class GoogleFitPanel extends StatefulWidget {
  const GoogleFitPanel({super.key});

  @override
  State<GoogleFitPanel> createState() => _GoogleFitPanelState();
}

class _GoogleFitPanelState extends State<GoogleFitPanel> {
  bool _busy = false;
  GoogleFitSyncResult? _result;

  /// Ejecuta la sincronización y muestra el resumen en un SnackBar.
  Future<void> _connect() async {
    setState(() => _busy = true);
    final result = await HealthDataService.syncFromGoogleFit();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(result.message)));
  }

  /// Abre Play Store para instalar Health Connect (Android 13 o anterior).
  Future<void> _install() async {
    setState(() => _busy = true);
    await GoogleFitService.instance.installHealthConnect();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  /// Texto de estado según el último resultado de sincronización.
  String get _status {
    final result = _result;
    if (result == null) {
      return 'Conecta Google Fit para reforzar pasos, calorías, distancia, '
          'agua y sueño con los datos de tu teléfono o reloj.';
    }
    return result.message;
  }

  /// Icono y color del estado.
  (IconData, Color) _visual(ColorScheme scheme) {
    final result = _result;
    if (result == null) {
      return (Icons.health_and_safety_outlined, scheme.primary);
    }
    if (!result.available) {
      return (Icons.error_outline_rounded, scheme.error);
    }
    if (!result.authorized) {
      return (Icons.lock_outline_rounded, scheme.secondary);
    }
    return (Icons.verified_rounded, scheme.primary);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final (icon, color) = _visual(scheme);
    final needsInstall = _result != null && !_result!.available;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppThemeRadius.medium,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Google Fit / Health Connect',
                  style: theme.titleMedium,
                ),
              ),
              if (_busy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(_status, style: theme.bodyMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: _busy ? null : _connect,
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Conectar y sincronizar'),
              ),
              if (needsInstall)
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : _install,
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Instalar Health Connect'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}