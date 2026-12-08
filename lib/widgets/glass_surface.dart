import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../state/settings_scope.dart';
import 'expressive_field.dart';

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


/// ¿Está activo el modo "Liquid Glass" en este punto del árbol?
///
/// Se usa en las superficies que no pasan por [SurfaceCard].
bool glassModeOn(BuildContext context) =>
    SettingsScope.maybeOf(context)?.glassMode ?? false;

/// Tarjeta adaptativa: el interruptor de Personalización decide el estilo.
///
/// - Apagado: tarjeta sólida de Material 3 Expressive (comportamiento
///   original, sin ningún coste extra).
/// - Encendido: tarjeta "Liquid Glass", translúcida y con desenfoque.
///
/// Sustituye a los `Container` con `surfaceContainerHigh` de las secciones
/// para que cambiar el interruptor se note en toda la app, no solo en Inicio.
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

  /// Color sólido cuando el modo Expressive está activo.
  final Color? color;
  final List<BoxShadow>? shadows;

  /// Fuerza el modo glass en esta tarjeta concreta, ignorando el ajuste
  /// global (p. ej. la píldora de navegación, siempre translúcida).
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
      // Material transparente: los SwitchListTile/ListTile de dentro pintan
      // su tinta sobre este Material, y así se ve aunque la tarjeta tenga
      // fondo (sin esto Flutter lanza "ink splashes may be invisible").
      child: Material(type: MaterialType.transparency, child: child),
    );
    final surface = GlassSurface(
      enabled: glass,
      borderRadius: borderRadius,
      child: card,
    );
    // El margin va FUERA del glass: si quedara dentro, el ClipRRect pintaría
    // el fondo translúcido también sobre él y las tarjetas quedarían
    // separadas por una franja difuminada.
    if (margin == null) return surface;
    return Padding(padding: margin!, child: surface);
  }
}
