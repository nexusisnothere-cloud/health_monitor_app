import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/motion.dart';

/// Fondo animado Material 3 Expressive para el registro/login:
/// manchas de color que flotan con curvas emphasized.
class LoginAtmosphere extends StatefulWidget {
  const LoginAtmosphere({super.key, required this.child});

  final Widget child;

  @override
  State<LoginAtmosphere> createState() => _LoginAtmosphereState();
}

class _LoginAtmosphereState extends State<LoginAtmosphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value * math.pi * 2;
        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: scheme.surface),
            _Blob(
              color: scheme.primary.withValues(alpha: 0.22),
              size: 280,
              alignment: Alignment(math.sin(t) * 0.6, -0.85 + math.cos(t) * 0.08),
            ),
            _Blob(
              color: scheme.tertiary.withValues(alpha: 0.18),
              size: 220,
              alignment: Alignment(
                0.85 - math.cos(t * 0.7) * 0.4,
                0.7 + math.sin(t * 0.9) * 0.12,
              ),
            ),
            _Blob(
              color: scheme.secondary.withValues(alpha: 0.16),
              size: 180,
              alignment: Alignment(
                -0.9 + math.sin(t * 1.1) * 0.2,
                0.2 + math.cos(t * 0.8) * 0.3,
              ),
            ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.color,
    required this.size,
    required this.alignment,
  });

  final Color color;
  final double size;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: AnimatedContainer(
          duration: Motion.long1,
          curve: Motion.emphasizedDecelerate,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(color: color, blurRadius: 80, spreadRadius: 20),
            ],
          ),
        ),
      ),
    );
  }
}
