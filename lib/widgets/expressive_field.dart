import 'package:material_ui/material_ui.dart';

import '../core/motion.dart';

/// Campo de texto con la forma y el movimiento de Material 3 Expressive:
/// contenedor redondeado, icono guía y respuesta animada al enfocar.
class ExpressiveField extends StatefulWidget {
  const ExpressiveField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.validator,
    this.hint,
    this.onSaved,
    this.suffix,
    this.obscureText = false,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final String? hint;
  final void Function(String?)? onSaved;
  final Widget? suffix;
  final bool obscureText;

  @override
  State<ExpressiveField> createState() => _ExpressiveFieldState();
}

class _ExpressiveFieldState extends State<ExpressiveField> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextFormField(
      controller: widget.controller,
      keyboardType: widget.keyboardType,
      obscureText: widget.obscureText,
      validator: widget.validator,
      onSaved: widget.onSaved,
      cursorRadius: const Radius.circular(8),
      style: TextStyle(fontSize: 16, color: scheme.onSurface),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        prefixIcon: Icon(widget.icon, color: scheme.primary),
        suffixIcon: widget.suffix,
      ),
    );
  }
}

/// Encabezado de sección con animación de entrada escalonada.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: AppThemeRadius.small,
            ),
            child: Icon(icon, size: 20, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: theme.bodyMedium),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Radios compartidos por los widgets de la interfaz.
class AppThemeRadius {
  AppThemeRadius._();

  static const BorderRadius small = BorderRadius.all(Radius.circular(16));
  static const BorderRadius medium = BorderRadius.all(Radius.circular(20));
  static const BorderRadius large = BorderRadius.all(Radius.circular(28));
}

/// Chip informativo con entrada animada.
class ExpressiveChip extends StatelessWidget {
  const ExpressiveChip({
    super.key,
    required this.label,
    required this.icon,
    this.color,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tone = color ?? scheme.secondaryContainer;
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: tone,
          borderRadius: AppThemeRadius.small,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: scheme.onSecondaryContainer),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
