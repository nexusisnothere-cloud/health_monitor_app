import 'package:flutter/material.dart';

import '../core/motion.dart';
import '../services/reminder_service.dart';

/// Tarjeta "Recordatorios" de Personalización.
///
/// Interruptor + hora editable para cada aviso diario. Al encender uno se
/// pide el permiso de notificaciones de Android (Android 13+) y se programa
/// la alarma; al apagar, se cancela.
class ReminderSettings extends StatefulWidget {
  const ReminderSettings({super.key});

  @override
  State<ReminderSettings> createState() => _ReminderSettingsState();
}

class _ReminderSettingsState extends State<ReminderSettings> {
  // Se muestran los valores de fábrica de inmediato y luego se sustituyen
  // por los guardados: sin spinner, la pantalla nunca "parpadea".
  List<ReminderConfig> _configs = ReminderService.defaults;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final configs = await ReminderService.load();
    if (!mounted) return;
    setState(() => _configs = configs);
  }

  Future<void> _toggle(ReminderConfig config, bool value) async {
    setState(() {
      _configs = _configs
          .map((item) => item.id == config.id ? item.copyWith(enabled: value) : item)
          .toList();
    });
    if (value) {
      // Sin permiso no hay aviso: se pide aquí, la primera vez que enciende.
      final granted = await ReminderService.setEnabled(config.id, true);
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Activa las notificaciones de Vitals en los ajustes de Android.',
            ),
          ),
        );
      }
    } else {
      await ReminderService.setEnabled(config.id, false);
    }
    await _load();
  }

  Future<void> _pickTime(ReminderConfig config) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: config.hour, minute: config.minute),
      helpText: 'Hora del recordatorio',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    await ReminderService.setTime(config.id, picked);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final configs = _configs;

    return RevealIn(
      index: 3,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (final config in configs)
                SwitchListTile(
                  title: Text(config.title),
                  subtitle: Text(
                    config.enabled
                        ? 'Todos los días a las ${config.timeLabel}'
                        : 'Desactivado',
                  ),
                  value: config.enabled,
                  onChanged: (value) => _toggle(config, value),
                  secondary: IconButton(
                    tooltip: 'Cambiar hora',
                    icon: const Icon(Icons.schedule_rounded),
                    onPressed: () => _pickTime(config),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(
                  'Los avisos llegan aunque la app esté cerrada. Se pueden '
                  'silenciar en cualquier momento desde aquí.',
                  style: theme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
