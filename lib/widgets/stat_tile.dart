import 'package:flutter/material.dart';

import '../core/motion.dart';
import 'expressive_field.dart';
import 'glass_surface.dart';

/// Tarjeta de estadística con animación Material 3 Expressive: al aparecer
/// el valor sube desde cero y la barra de progreso se llena con la curva
/// emphasized. Con el modo experimental "Liquid Glass" la tarjeta se ve
/// translúcida (GlassSurface).
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.decimals = 0,
    this.suffix = '',
    this.progress,
    this.caption,
    this.glass = false,
  });

  final IconData icon;
  final String label;
  final num value;
  final Color color;
  final int decimals;
  final String suffix;

  /// Progreso de 0 a 1. Si es nulo no se dibuja la barra.
  final double? progress;
  final String? caption;

  /// Modo experimental Liquid Glass (viene de SettingsScope.glassMode).
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: glass
            ? Colors.transparent
            : scheme.surfaceContainerHigh,
        borderRadius: AppThemeRadius.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: AppThemeRadius.small,
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: theme.labelLarge)),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedCount(
            value,
            decimals: decimals,
            suffix: suffix,
            style: theme.headlineSmall,
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            RepaintBoundary(
              child: _ProgressBar(
                progress: progress!.clamp(0.0, 1.0),
                color: color,
              ),
            ),
          ],
          if (caption != null) ...[
            const SizedBox(height: 8),
            Text(caption!, style: theme.bodyMedium),
          ],
        ],
      ),
    );
    return GlassSurface(
      enabled: glass,
      borderRadius: AppThemeRadius.medium,
      child: card,
    );
  }
}


class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: progress),
        duration: Motion.extraLong,
        curve: Motion.emphasizedDecelerate,
        builder: (context, animated, _) => LinearProgressIndicator(
          value: animated,
          minHeight: 8,
          backgroundColor: scheme.surfaceContainerHighest,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ),
    );
  }
}
