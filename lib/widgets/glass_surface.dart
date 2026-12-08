import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../state/settings_scope.dart';
import 'expressive_field.dart';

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

bool glassModeOn(BuildContext context) =>
    SettingsScope.maybeOf(context)?.glassMode ?? false;

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = AppThemeRadius.medium,
    this.color,
    this.shadows,
    this.forceGlass,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius borderRadius;

  final Color? color;
  final List<BoxShadow>? shadows;

  final bool? forceGlass;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final glass = forceGlass ?? glassModeOn(context);
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: glass
            ? Colors.transparent
            : (color ?? scheme.surfaceContainerHigh),
        borderRadius: borderRadius,
        boxShadow: glass ? null : shadows,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    final surface = GlassSurface(
      enabled: glass,
      borderRadius: borderRadius,
      child: card,
    );
    if (margin == null) return surface;
    return Padding(padding: margin!, child: surface);
  }
}