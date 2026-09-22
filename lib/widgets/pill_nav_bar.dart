import 'package:flutter/material.dart';

import '../core/motion.dart';
import 'expressive_field.dart';

/// Un destino de la píldora de navegación.
class PillDestination {
  final IconData icon;
  final String label;

  const PillDestination({required this.icon, required this.label});
}

/// Píldora de navegación de Material 3 Expressive.
///
/// Flota separada del borde inferior (nunca pegada a la barra del sistema) y
/// el destino activo se expande mostrando su etiqueta con una animación de
/// resorte. Los destinos inactivos muestran solo el icono.
class PillNavBar extends StatelessWidget {
  const PillNavBar({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<PillDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: 12 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: AppThemeRadius.large,
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.16),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var index = 0; index < destinations.length; index++)
              _PillItem(
                destination: destinations[index],
                selected: index == currentIndex,
                onTap: () => onSelect(index),
              ),
          ],
        ),
      ),
    );
  }
}

class _PillItem extends StatelessWidget {
  const _PillItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final PillDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PressableScale(
      onTap: onTap,
      scale: 0.9,
      child: AnimatedContainer(
        duration: Motion.medium2,
        curve: Motion.emphasizedDecelerate,
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 18 : 12,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : Colors.transparent,
          borderRadius: AppThemeRadius.large,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              destination.icon,
              size: 24,
              color: selected
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            ),
            AnimatedSize(
              duration: Motion.medium2,
              curve: Motion.emphasizedDecelerate,
              child: selected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        destination.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
