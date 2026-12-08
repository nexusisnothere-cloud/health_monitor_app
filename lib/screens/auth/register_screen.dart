import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_colors.dart';
import '../../core/motion.dart';
import '../../core/units.dart';
import '../../firebase_service.dart';
import '../../models/user_profile.dart';
import '../../services/firebase_profile_service.dart';
import '../../system_permission_service.dart';
import '../../widgets/expressive_field.dart';
import '../../widgets/login_atmosphere.dart';

/// Registro de la cuenta. El género elegido aquí desbloquea la interfaz:
/// masculino (monitor normal) o femenino (calendario del periodo y
/// recomendaciones por fase del ciclo). La edad determina, además, los
/// cuidados de adulto mayor (50+, sin importar el género).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onRegistered, this.onBack});

  final ValueChanged<UserProfile> onRegistered;

  /// Regreso a la pantalla de bienvenida (opcional).
  final VoidCallback? onBack;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _paternalController = TextEditingController();
  final _maternalController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _conditionController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _gender = 'Hombre';
  String _condition = 'Ninguna';
  File? _photo;
  bool _isSaving = false;
  bool _obscurePassword = true;
  String? _error;

  static const List<String> _conditions = [
    'Ninguna',
    'Diabetes tipo 1',
    'Diabetes tipo 2',
    'Hipertensión',
    'Colesterol alto',
    'Otra',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _paternalController.dispose();
    _maternalController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _conditionController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked == null) return;
      setState(() => _photo = File(picked.path));
    } catch (error) {
      debugPrint('Registro: no se pudo elegir la foto: $error');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final permissions =
          await SystemPermissionService.requestSensorPermissions();
      final pedometerGranted =
          permissions.values.isEmpty || permissions.values.every((ok) => ok);
      final accelGranted =
          await SystemPermissionService.isAccelerometerAvailable();

      var uid = '';
      var email = _emailController.text.trim();
      final password = _passwordController.text.trim();
      // Cuenta en la nube solo si la persona llenó ambos campos. Si Firebase
      // rechaza el registro (correo repetido, contraseña débil, etc.) se
      // cancela y se muestra el motivo: nunca una cuenta local silenciosa
      // que después no podría iniciar sesión en otro dispositivo.
      final wantsCloudAccount = email.isNotEmpty || password.isNotEmpty;
      if (wantsCloudAccount && FirebaseService.isReady) {
        try {
          final credential = await FirebaseService.createAccount(
            email: email,
            password: password,
          );
          uid = credential.user?.uid ?? '';
          email = credential.user?.email ?? email;
        } on FirebaseAuthException catch (error) {
          if (!mounted) return;
          setState(() {
            _isSaving = false;
            _error = _authMessage(error.code);
          });
          return;
        }
      } else if (wantsCloudAccount) {
        // Sin Firebase configurado en este dispositivo, la app continúa
        // con una cuenta local para no bloquear el registro.
        debugPrint('Registro: Firebase no disponible, cuenta local.');
      }

      final profile = UserProfile(
        uid: uid,
        nombre: _nameController.text.trim(),
        apellidoPaterno: _paternalController.text.trim(),
        apellidoMaterno: _maternalController.text.trim(),
        edad: int.parse(_ageController.text.trim()),
        peso:
            parseWeightKg(_weightController.text.trim()) ??
            double.parse(_weightController.text.trim()),
        estatura:
            parseHeightCm(_heightController.text.trim()) ??
            double.parse(_heightController.text.trim()),
        alergias: '',
        enfermedadesCronicas: _condition == 'Otra'
            ? _conditionController.text.trim()
            : _condition,
        accelPermission: accelGranted,
        pedometerPermission: pedometerGranted,
        condicionCronica: _condition == 'Otra'
            ? _conditionController.text.trim()
            : _condition,
        email: email,
        genero: _gender,
        fotoPerfilUrl: _photo?.path ?? '',
      );

      final saved = await FirebaseProfileService.instance.save(
        profile,
        photo: _photo,
      );
      if (!mounted) return;
      widget.onRegistered(saved);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = 'No se pudo guardar el registro. Inténtalo de nuevo.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Registro rápido con Google.
  ///
  /// La cuenta de Google aporta el correo y la identidad, pero no los datos
  /// corporales: edad, peso y estatura siguen siendo necesarios para calcular
  /// calorías, distancia e IMC, así que se validan antes de abrir Google.
  Future<void> _registerWithGoogle() async {
    final missing = <String>[];
    if (_nameController.text.trim().isEmpty) missing.add('nombre');
    if (int.tryParse(_ageController.text.trim()) == null) missing.add('edad');
    if (parseWeightKg(_weightController.text.trim()) == null) {
      missing.add('peso');
    }
    if (parseHeightCm(_heightController.text.trim()) == null) {
      missing.add('estatura');
    }
    if (missing.isNotEmpty) {
      setState(() {
        _error =
            'Completa antes: ${missing.join(', ')}. Google aporta tu correo, '
            'pero los datos de salud son necesarios para calcular tus métricas.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final credential = await FirebaseService.signInWithGoogle();
      final user = credential?.user;
      if (user == null) {
        // La persona canceló la ventana de Google: no es un error.
        if (mounted) setState(() => _isSaving = false);
        return;
      }

      final permissions =
          await SystemPermissionService.requestSensorPermissions();
      final pedometerGranted =
          permissions.values.isEmpty || permissions.values.every((ok) => ok);
      final accelGranted =
          await SystemPermissionService.isAccelerometerAvailable();

      final profile = UserProfile(
        uid: user.uid,
        nombre: _nameController.text.trim(),
        apellidoPaterno: _paternalController.text.trim(),
        apellidoMaterno: _maternalController.text.trim(),
        edad: int.parse(_ageController.text.trim()),
        peso: parseWeightKg(_weightController.text.trim())!,
        estatura: parseHeightCm(_heightController.text.trim())!,
        alergias: '',
        enfermedadesCronicas: _condition == 'Otra'
            ? _conditionController.text.trim()
            : _condition,
        accelPermission: accelGranted,
        pedometerPermission: pedometerGranted,
        condicionCronica: _condition == 'Otra'
            ? _conditionController.text.trim()
            : _condition,
        email: user.email ?? _emailController.text.trim(),
        genero: _gender,
        fotoPerfilUrl: _photo?.path ?? '',
      );

      final saved = await FirebaseProfileService.instance.save(
        profile,
        photo: _photo,
      );
      if (!mounted) return;
      widget.onRegistered(saved);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _error = _authMessage(error.code));
    } catch (error) {
      debugPrint('Registro con Google fallo: $error');
      if (!mounted) return;
      setState(() => _error = FirebaseService.describeGoogleSignInError(error));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    return null;
  }

  /// Mensajes claros para los errores conocidos de Firebase Auth.
  String _authMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Ese correo ya tiene una cuenta. Inicia sesión con él.';
      case 'invalid-email':
        return 'El correo no tiene un formato válido.';
      case 'weak-password':
        return 'La contraseña es muy débil: mínimo 6 caracteres.';
      case 'network-request-failed':
        return 'Sin conexión. Revisa tu internet e inténtalo de nuevo.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera un momento.';
      default:
        return 'No se pudo crear la cuenta ($code).';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: LoginAtmosphere(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              children: [
                if (widget.onBack != null) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton.filledTonal(
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                RevealIn(
                  index: 0,
                  child: Text('Crea tu cuenta', style: theme.displaySmall),
                ),
                const SizedBox(height: 6),
                RevealIn(
                  index: 1,
                  child: Text(
                    'El género desbloquea tu interfaz. Si tienes 50 años o más '
                    'también activamos los cuidados de adulto mayor.',
                    style: theme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 20),
                RevealIn(
                  index: 2,
                  child: Center(
                    child: PressableScale(
                      onTap: _pickPhoto,
                      child: CircleAvatar(
                        radius: 48,
                        backgroundColor: scheme.primaryContainer,
                        backgroundImage: _photo == null
                            ? null
                            : FileImage(_photo!),
                        child: _photo == null
                            ? Icon(
                                Icons.add_a_photo_rounded,
                                color: scheme.onPrimaryContainer,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Foto de perfil (opcional)',
                    style: theme.labelLarge,
                  ),
                ),
                const SizedBox(height: 20),
                ExpressiveField(
                  controller: _nameController,
                  label: 'Nombre',
                  hint: 'Ej. Ana',
                  icon: Icons.person_rounded,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                ExpressiveField(
                  controller: _paternalController,
                  label: 'Apellido paterno',
                  hint: 'Ej. Pérez',
                  icon: Icons.badge_rounded,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                ExpressiveField(
                  controller: _maternalController,
                  label: 'Apellido materno',
                  hint: 'Ej. Gómez (opcional)',
                  icon: Icons.badge_outlined,
                ),
                const SizedBox(height: 16),
                Text('Género', style: theme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'Hombre',
                      label: Text('Hombre'),
                      icon: Icon(Icons.male_rounded),
                    ),
                    ButtonSegment(
                      value: 'Mujer',
                      label: Text('Mujer'),
                      icon: Icon(Icons.female_rounded),
                    ),
                  ],
                  selected: {_gender},
                  onSelectionChanged: (value) {
                    setState(() => _gender = value.first);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  _gender == 'Mujer'
                      ? 'Se activará el calendario del periodo y recomendaciones del ciclo.'
                      : 'Se mostrará el monitor de salud estándar.',
                  style: theme.bodyMedium,
                ),
                const SizedBox(height: 16),
                ExpressiveField(
                  controller: _ageController,
                  label: 'Edad (años)',
                  hint: 'Ej. 32',
                  icon: Icons.cake_rounded,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final age = int.tryParse(value?.trim() ?? '');
                    if (age == null || age < 1 || age > 120) {
                      return 'Escribe una edad válida';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                ExpressiveField(
                  controller: _weightController,
                  label: 'Peso (kg)',
                  hint: 'Ej. 70 o 70.5',
                  icon: Icons.monitor_weight_rounded,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    if (parseWeightKg(value) == null) {
                      return 'Escribe tu peso en kg: 70 o 70.5';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                ExpressiveField(
                  controller: _heightController,
                  label: 'Estatura (cm)',
                  hint: 'Ej. 170 o 1.70',
                  icon: Icons.height_rounded,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final cm = parseHeightCm(value);
                    if (cm == null) {
                      return 'Escribe tu estatura: 170 o 1.70';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _condition,
                  decoration: const InputDecoration(
                    labelText: 'Padecimiento crónico',
                    prefixIcon: Icon(Icons.healing_rounded),
                  ),
                  items: [
                    for (final item in _conditions)
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _condition = value);
                  },
                ),
                if (_condition == 'Otra') ...[
                  const SizedBox(height: 12),
                  ExpressiveField(
                    controller: _conditionController,
                    label: 'Describe tu padecimiento',
                    icon: Icons.notes_rounded,
                    validator: _required,
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  'Cuenta (opcional, para sincronizar en la nube)',
                  style: theme.titleMedium,
                ),
                const SizedBox(height: 8),
                ExpressiveField(
                  controller: _emailController,
                  label: 'Correo',
                  icon: Icons.mail_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    final password = _passwordController.text;
                    if (email.isEmpty && password.isNotEmpty) {
                      return 'Escribe tu correo para sincronizar';
                    }
                    if (email.isEmpty) return null;
                    if (!email.contains('@') || !email.contains('.')) {
                      return 'Correo no válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                ExpressiveField(
                  controller: _passwordController,
                  label: 'Contraseña (mínimo 6 caracteres)',
                  icon: Icons.lock_rounded,
                  obscureText: _obscurePassword,
                  suffix: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  validator: (value) {
                    final password = value ?? '';
                    final email = _emailController.text.trim();
                    if (password.isEmpty && email.isNotEmpty) {
                      return 'Escribe tu contraseña (mínimo 6)';
                    }
                    if (password.isNotEmpty && password.length < 6) {
                      return 'Mínimo 6 caracteres';
                    }
                    return null;
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: AppColors.danger)),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Registrarme y empezar en cero'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _registerWithGoogle,
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                  label: const Text('Registrarme con Google'),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Con Google creamos tu cuenta usando tu correo; los datos '
                    'del formulario se guardan en el mismo perfil.',
                    textAlign: TextAlign.center,
                    style: theme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
