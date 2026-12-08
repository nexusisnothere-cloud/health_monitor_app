import 'package:material_ui/material_ui.dart';

import '../state/settings_scope.dart';

/// Interruptor de estilo en Personalización: Material 3 Expressive </
/// Liquid Glass.
///
/// Apagado, las tarjetas usan el estilo Expressive original (sólido, sin
/// ningún desenfoque). Encendido, [SurfaceCard] las vuelve translúcidas.
/// La preferencia se guarda en el dispositivo y se aplica al instante.
class GlassModeSwitch extends StatelessWidget {
  const GlassModeSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SwitchListTile(
      title: const Text('Estilo Liquid Glass'),
      subtitle: Text(
        'Ahora: ${settings.glassMode ? 'Liquid Glass (translúcido)' : 'Material 3 Expressive'}. '
        'Encendido, las tarjetas se vuelven translúcidas con desenfoque.',
      ),
      value: settings.glassMode,
      onChanged: settings.onGlassModeChanged,
      secondary: Icon(
        settings.glassMode ? Icons.blur_on_rounded : Icons.auto_awesome,
        color: scheme.primary,
      ),
    );
  }
}
