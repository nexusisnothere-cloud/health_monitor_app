import 'dart:ui';

import 'package:flutter/material.dart';

/// Superficie translúcida estilo "Liquid Glass" (inspirada en iOS 26).
///
/// [EXPERIMENTAL]: se activa con el interruptor de Personalización. Apagada,
/// el coste es cero: devuelve el hijo tal cual, sin BackdropFilter, para no
/// penalizar el rendimiento (petición de optimización de v9).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.enabled,
    required this.borderRadius,
    required this.child,
    this.blur = 22,
    this.opacity = 0.55,
  });

  final bool enabled;
  final BorderRadius borderRadius;
  final double blur;
  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final tint = isLight
        ? Colors.white.withValues(alpha: opacity)
        : const Color(0xFF1F2430).withValues(alpha: opacity);
    final shine = isLight ? 0.55 : 0.22;

    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: [
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [tint, Color.lerp(tint, Colors.white, shine)!],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: isLight ? .45 : .16),
                    width: 1,
                  ),
                  borderRadius: borderRadius,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
