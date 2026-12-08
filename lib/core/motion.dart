import 'package:material_ui/material_ui.dart';

/// Tokens de movimiento de Material 3 Expressive (Android 16 / API 36).
/// Las curvas y duraciones siguen el sistema de movimiento de M3 Expressive:
/// entradas desaceleradas (emphasized decelerate) y salidas aceleradas.
class Motion {
  Motion._();

  // Curvas del sistema.
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);
  static const Curve standard = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve springy = Cubic(0.34, 1.56, 0.64, 1.0);

  // Duraciones (ms) del sistema M3 Expressive.
  static const Duration short1 = Duration(milliseconds: 50);
  static const Duration short2 = Duration(milliseconds: 100);
  static const Duration short4 = Duration(milliseconds: 200);
  static const Duration medium1 = Duration(milliseconds: 250);
  static const Duration medium2 = Duration(milliseconds: 300);
  static const Duration long1 = Duration(milliseconds: 450);
  static const Duration long2 = Duration(milliseconds: 500);
  static const Duration extraLong = Duration(milliseconds: 700);

  /// Intervalo de una entrada escalonada (staggered) para listas y paneles.
  static Interval staggered(int index, {int count = 6, double span = 0.55}) {
    final step = span / count;
    final begin = (index * step).clamp(0.0, 1.0 - step);
    return Interval(
      begin,
      (begin + step * 2.2).clamp(0.0, 1.0),
      curve: emphasizedDecelerate,
    );
  }
}

/// Numero que se anima hasta su nuevo valor con la curva emphasized.
/// Se usa en los medidores de estadisticas.
class AnimatedCount extends StatelessWidget {
  final num value;
  final int decimals;
  final TextStyle? style;
  final String suffix;
  final Duration duration;

  const AnimatedCount(
    this.value, {
    super.key,
    this.decimals = 0,
    this.style,
    this.suffix = '',
    this.duration = Motion.long2,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Motion.emphasizedDecelerate,
      builder: (context, animated, _) {
        final text = decimals == 0
            ? animated.round().toString()
            : animated.toStringAsFixed(decimals);
        return Text('$text$suffix', style: style);
      },
    );
  }
}

/// Entrada escalonada: fade + leve desplazamiento + escala.
/// Se reproduce una sola vez cuando el widget aparece.
class RevealIn extends StatefulWidget {
  final Widget child;
  final int index;
  final int count;
  final Offset offset;

  const RevealIn({
    super.key,
    required this.child,
    this.index = 0,
    this.count = 6,
    this.offset = const Offset(0, 0.06),
  });

  @override
  State<RevealIn> createState() => _RevealInState();
}

class _RevealInState extends State<RevealIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Motion.long1);
    // El escalonado se logra con una curva Interval sobre un controlador
    // único: sin timers pendientes y con movimiento emphasized de M3.
    final start = (0.05 * widget.index).clamp(0.0, 0.6);
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1.0, curve: Motion.emphasizedDecelerate),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, child) {
        final value = _progress.value;
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              widget.offset.dx * (1 - value) * 100,
              widget.offset.dy * (1 - value) * 100,
            ),
            child: Transform.scale(
              scale: 0.96 + (0.04 * value),
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Boton/tarjeta que se comprime al presionar (respuesta tactil expresiva).
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final BorderRadius? borderRadius;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
    this.borderRadius,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.onTap == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: widget.onTap == null
            ? null
            : (_) => setState(() => _pressed = true),
        onTapCancel: widget.onTap == null
            ? null
            : () => setState(() => _pressed = false),
        onTapUp: widget.onTap == null
            ? null
            : (_) {
                setState(() => _pressed = false);
                widget.onTap!.call();
              },
        child: AnimatedScale(
          scale: _pressed ? widget.scale : 1.0,
          duration: Motion.short4,
          curve: Motion.emphasizedDecelerate,
          child: widget.child,
        ),
      ),
    );
  }
}
