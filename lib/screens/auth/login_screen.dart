import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_config.dart';
import '../../core/motion.dart';
import '../../firebase_service.dart';
import '../../models/user_profile.dart';
import '../../services/biometric_service.dart';
import '../../services/session_store.dart';
import '../../widgets/expressive_field.dart';
import '../../widgets/login_atmosphere.dart';

/// Acceso a una cuenta ya registrada: correo y contraseña, Google con un
/// toque o verificación con la huella dactilar del dispositivo cuando
/// hay una cuenta guardada en él. Aquí se regresa después de cerrar
/// sesión, sin volver a llenar el registro completo.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onAuthenticated,
    this.onCreateAccount,
    this.onBack,
  });

  final ValueChanged<UserProfile> onAuthenticated;
  final VoidCallback? onCreateAccount;
  final VoidCallback? onBack;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _googleLoading = false;
  bool _unlocking = false;
  bool _obscure = true;
  String? _error;

  /// Última cuenta autenticada en este dispositivo (sobrevive al cierre
  /// de sesión) y disponibilidad de biometría para el desbloqueo rápido.
  Map<String, dynamic>? _lastAccount;
  bool _biometricsReady = false;

  @override
  void initState() {
    super.initState();
    _loadQuickUnlock();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadQuickUnlock() async {
    final saved = await SessionStore.loadMap(AppConfig.keyLastAccountJson);
    final available = saved != null && await BiometricService.isAvailable();
    if (!mounted) return;
    setState(() {
      _lastAccount = saved;
      _biometricsReady = available;
    });
  }

  /// Login con correo y contraseña de Firebase Auth. Si la persona ya
  /// tiene perfil guardado en la nube, se restaura tal cual.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final credential = await FirebaseService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      final profile = await _resolveProfile(credential);
      if (!mounted) return;
      widget.onAuthenticated(profile);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _error = _messageFor(error.code));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo iniciar sesión. Revisa tu conexión.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Reconstruye el perfil: primero la copia de la nube (registro previo
  /// con datos completos) y, si no existe todavía, un perfil mínimo con
  /// lo que trae la cuenta (nombre, correo y foto de Google).
  Future<UserProfile> _resolveProfile(UserCredential credential) async {
    final user = credential.user;
    if (user == null) {
      throw StateError('La sesión se cerró inmediatamente.');
    }
    final remote = await FirebaseService.fetchProfile(user.uid);
    if (remote != null) {
      return UserProfile.fromMap({
        ...remote,
        'uid': user.uid,
        'email': user.email ?? '',
      });
    }
    final parts = (user.displayName ?? '').trim().split(RegExp(r'\s+'));
    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      nombre: parts.isEmpty || parts.first.isEmpty ? 'Usuario' : parts.first,
      apellidoPaterno: parts.length > 1 ? parts.sublist(1).join(' ') : '',
      apellidoMaterno: '',
      edad: 0,
      peso: 0,
      estatura: 0,
      alergias: '',
      enfermedadesCronicas: '',
      accelPermission: false,
      pedometerPermission: false,
      condicionCronica: 'Ninguna',
      fotoPerfilUrl: user.photoURL ?? '',
    );
  }

  /// Acceso con Google: una sola cuenta de Google del teléfono, sin
  /// escribir contraseñas. Si la persona cancela el diálogo, no pasa nada.
  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      final credential = await FirebaseService.signInWithGoogle();
      if (credential == null) return;
      final profile = await _resolveProfile(credential);
      if (!mounted) return;
      widget.onAuthenticated(profile);
    } catch (error) {
      debugPrint('Acceso con Google fallo: $error');
      if (!mounted) return;
      setState(() => _error = FirebaseService.describeGoogleSignInError(error));
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  /// Desbloqueo rápido: verifica la identidad con la biometría del
  /// dispositivo y reanuda la última cuenta guardada en el teléfono.
  Future<void> _unlockWithBiometrics() async {
    final saved = _lastAccount;
    if (saved == null) return;
    final name = UserProfile.fromMap(saved).displayName;
    setState(() {
      _unlocking = true;
      _error = null;
    });
    final verified = await BiometricService.authenticate(
      'Verifica tu identidad para entrar como $name',
    );
    if (!verified) {
      if (!mounted) return;
      setState(() {
        _unlocking = false;
        _error = 'No se verificó tu identidad. Inténtalo de nuevo.';
      });
      return;
    }
    final profile = UserProfile.fromMap(saved);
    if (!mounted) return;
    setState(() => _unlocking = false);
    widget.onAuthenticated(profile);
  }

  String _messageFor(String code) {
    switch (code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos.';
      case 'user-disabled':
        return 'Esta cuenta está deshabilitada.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera un momento.';
      case 'network-request-failed':
        return 'Sin conexión. Revisa tu internet.';
      case 'invalid-email':
        return 'El correo no tiene un formato válido.';
      default:
        return 'No se pudo iniciar sesión ($code).';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Scaffold(
      body: LoginAtmosphere(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              children: [
                if (widget.onBack != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton.filledTonal(
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                const SizedBox(height: 8),
                RevealIn(
                  index: 0,
                  child: Text('Bienvenido de nuevo', style: text.displaySmall),
                ),
                const SizedBox(height: 6),
                RevealIn(
                  index: 1,
                  child: Text(
                    'Entra a tu cuenta registrada y sigue donde quedaste.',
                    style: text.bodyMedium,
                  ),
                ),
                if (_biometricsReady) ...[
                  const SizedBox(height: 24),
                  RevealIn(index: 2, child: _quickUnlockCard(theme)),
                ],
                const SizedBox(height: 24),
                RevealIn(index: 3, child: _googleButton()),
                const SizedBox(height: 20),
                RevealIn(
                  index: 4,
                  child: Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('o con tu correo', style: text.bodySmall),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                ExpressiveField(
                  controller: _emailController,
                  label: 'Correo',
                  icon: Icons.mail_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'Escribe tu correo';
                    if (!email.contains('@') || !email.contains('.')) {
                      return 'Correo no válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                ExpressiveField(
                  controller: _passwordController,
                  label: 'Contraseña',
                  icon: Icons.lock_rounded,
                  obscureText: _obscure,
                  suffix: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  validator: (value) {
                    if ((value ?? '').length < 6) {
                      return 'Mínimo 6 caracteres';
                    }
                    return null;
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: 20),
                RevealIn(
                  index: 5,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Iniciar sesión'),
                  ),
                ),
                if (widget.onCreateAccount != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('¿Aún no tienes cuenta?'),
                      TextButton(
                        onPressed: widget.onCreateAccount,
                        child: const Text('Crear una'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tarjeta de desbloqueo rápido con la huella dactilar: reanuda la
  /// última cuenta usada en este teléfono tras verificar la identidad.
  Widget _quickUnlockCard(ThemeData theme) {
    final scheme = theme.colorScheme;
    final saved = _lastAccount!;
    final name = UserProfile.fromMap(saved).displayName;
    final email = (saved['email'] as String?) ?? '';
    return PressableScale(
      onTap: _unlocking ? null : _unlockWithBiometrics,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: AppThemeRadius.medium,
        ),
        child: Row(
          children: [
            _unlocking
                ? const SizedBox(
                    width: 52,
                    height: 52,
                    child: Center(
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                    ),
                  )
                : Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.primary,
                    ),
                    child: Icon(
                      Icons.fingerprint_rounded,
                      color: scheme.onPrimary,
                      size: 32,
                    ),
                  ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Entrar con huella',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email.isEmpty ? name : '$name · $email',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Verifica tu identidad con tu huella dactilar',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onPrimaryContainer),
          ],
        ),
      ),
    );
  }

  /// Botón de Google con la marca característica.
  Widget _googleButton() {
    return OutlinedButton(
      onPressed: _googleLoading ? null : _signInWithGoogle,
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      child: _googleLoading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _googleMark(),
                const SizedBox(width: 10),
                const Text('Continuar con Google'),
              ],
            ),
    );
  }

  Widget _googleMark() {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFF4285F4),
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }
}
