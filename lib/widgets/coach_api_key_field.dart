import 'package:material_ui/material_ui.dart';

import '../services/health_coach_service.dart';

/// Campo opcional para la clave de Gemini del Coach de salud [EXPERIMENTAL].
///
/// La clave se guarda solo en el teléfono (SharedPreferences) y nunca se
/// sube a la nube. Sin clave, el coach sigue funcionando con reglas locales.
class CoachApiKeyField extends StatefulWidget {
  const CoachApiKeyField({super.key});

  @override
  State<CoachApiKeyField> createState() => _CoachApiKeyFieldState();
}

class _CoachApiKeyFieldState extends State<CoachApiKeyField> {
  final _controller = TextEditingController();
  bool _loading = true;
  bool _obscured = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final key = await HealthCoachService.loadApiKey();
    if (!mounted) return;
    _controller.text = key;
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    await HealthCoachService.saveApiKey(_controller.text);
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _controller.text.trim().isEmpty
              ? 'Coach en modo local (sin IA).'
              : 'Clave guardada. El coach usará Gemini.',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    if (_loading) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Coach con IA (experimental)',
          style: theme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Pega tu clave de Gemini para consejos más personales. '
          'Sin clave, Vitals sugiere igual con reglas locales.',
          style: theme.bodySmall,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _controller,
          obscureText: _obscured,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: 'Clave de API (Gemini)',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: _obscured ? 'Mostrar' : 'Ocultar',
              icon: Icon(
                _obscured ? Icons.visibility_off : Icons.visibility,
              ),
              onPressed: () => setState(() => _obscured = !_obscured),
            ),
          ),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonal(
            onPressed: _save,
            child: const Text('Guardar clave'),
          ),
        ),
      ],
    );
  }
}
