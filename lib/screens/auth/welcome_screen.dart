import 'package:material_ui/material_ui.dart';

import '../../core/motion.dart';
import '../../widgets/login_atmosphere.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.onLogin,
    required this.onCreateAccount,
  });

  final VoidCallback onLogin;
  final VoidCallback onCreateAccount;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final Animation<double> _heartScale;
  late final Animation<double> _haloOpacity;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _heartScale = Tween<double>(begin: 0.94, end: 1.08).animate(
      CurvedAnimation(parent: _pulse, curve: Motion.springy),
    );
    _haloOpacity = Tween<double>(begin: 0.10, end: 0.28).animate(
      CurvedAnimation(parent: _pulse, curve: Motion.emphasized),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final scheme = theme.colorScheme;
    return Scaffold(
      body: LoginAtmosphere(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      children: [
                        _pulseHeart(scheme),
                        const SizedBox(height: 28),
                        _header(text),
                        const SizedBox(height: 24),
                        _chips(),
                      ],
                    ),
                  ),
                ),
              ),
              _buttons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pulseHeart(ColorScheme scheme) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        return Container(
          width: 168,
          height: 168,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.primary.withValues(alpha: _haloOpacity.value),
          ),
          child: Transform.scale(
            scale: _heartScale.value,
            child: child,
          ),
        );
      },
      child: Container(
        width: 112,
        height: 112,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.primaryContainer,
        ),
        child: Icon(
          Icons.favorite_rounded,
          size: 56,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }

  Widget _header(TextTheme text) {
    return Column(
      children: [
        RevealIn(
          index: 1,
          child: Text(
            'Health Monitor',
            style: text.displaySmall,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        RevealIn(
          index: 2,
          child: Text(
            'Tu salud, contada paso a paso. Empieza en cero y deja que '
            'el teléfono haga el resto.',
            style: text.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _chips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        RevealIn(
          index: 3,
          child: const _FeatureChip(
            icon: Icons.directions_run_rounded,
            label: 'Pasos',
          ),
        ),
        RevealIn(
          index: 4,
          child: const _FeatureChip(
            icon: Icons.bedtime_rounded,
            label: 'Sueño',
          ),
        ),
        RevealIn(
          index: 5,
          child: const _FeatureChip(
            icon: Icons.health_and_safety_rounded,
            label: 'Salud',
          ),
        ),
        RevealIn(
          index: 6,
          child: const _FeatureChip(
            icon: Icons.calendar_month_rounded,
            label: 'Ciclo',
          ),
        ),
      ],
    );
  }

  Widget _buttons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        children: [
          RevealIn(
            index: 7,
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: widget.onCreateAccount,
                child: const Text('Crear cuenta'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          RevealIn(
            index: 8,
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.tonal(
                onPressed: widget.onLogin,
                child: const Text('Ya tengo una cuenta'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: scheme.onSecondaryContainer),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: scheme.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}