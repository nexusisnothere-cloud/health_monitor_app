// ═══════════════════════════════════════════════════════════════════════
//  HEALTH MONITOR — Material 3 Expressive (Android 16 / API 36)
//  Punto de entrada, sesión persistente y puerta de autenticación.
// ═══════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_config.dart';
import 'firebase_service.dart';
import 'models/user_profile.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/home/home_module.dart';
import 'services/background_service.dart';
import 'services/health_coach_service.dart';
import 'services/metrics_service.dart';
import 'services/notification_service.dart';
import 'services/reminder_service.dart';
import 'services/session_store.dart';
import 'services/update_service.dart';
import 'state/settings_scope.dart';
import 'system_permission_service.dart';
import 'theme/app_theme.dart';
import 'widget_service.dart';

// Reexportaciones que consumen las pruebas y otras capas de la app.
export 'core/app_colors.dart' show AppColors;
export 'core/motion.dart' show Motion, AnimatedCount, RevealIn, PressableScale;
export 'models/user_profile.dart' show UserProfile;
export 'screens/home/home_module.dart' show HomeModule;
export 'state/settings_scope.dart' show AppSettings, SettingsScope;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  // Arranques que no deben bloquear el primer frame.
  unawaited(FirebaseService.ensureInitialized());
  unawaited(WidgetService.initializeInteractivity());
  unawaited(HealthCoachService.warmUp());
  // Las marcas de "ya anunciado" se cargan antes del primer chequeo.
  unawaited(UpdateService.ensureLoaded());

  runApp(const HealthMonitorApp());
}

/// Raíz de la aplicación: carga la personalización guardada, resuelve el
/// esquema de color (Material You o semilla propia) y monta la app.
class HealthMonitorApp extends StatefulWidget {
  const HealthMonitorApp({super.key});

  @override
  State<HealthMonitorApp> createState() => _HealthMonitorAppState();
}

class _HealthMonitorAppState extends State<HealthMonitorApp> {
  AppSettings _settings = AppSettings.defaults;
  bool _settingsLoaded = false;

  @override
  void initState() {
    super.initState();
    _restoreSettings();
  }

  Future<void> _restoreSettings() async {
    final raw = await SessionStore.loadMap(AppConfig.keySettingsJson);
    if (!mounted) return;
    setState(() {
      _settings = raw == null ? AppSettings.defaults : AppSettings.fromMap(raw);
      _settingsLoaded = true;
    });
  }

  Future<void> _persist(AppSettings settings) async {
    await SessionStore.saveMap(AppConfig.keySettingsJson, settings.toMap());
  }

  void _updateThemeMode(ThemeMode mode) {
    final updated = _settings.copyWith(themeMode: mode);
    setState(() => _settings = updated);
    unawaited(_persist(updated));
  }

  void _updateSeedColor(Color color) {
    final updated = _settings.copyWith(seedColor: color, useSystemColor: false);
    setState(() => _settings = updated);
    unawaited(_persist(updated));
  }

  void _updateAmoled(bool value) {
    final updated = _settings.copyWith(amoled: value);
    setState(() => _settings = updated);
    unawaited(_persist(updated));
  }

  void _updateUseSystemColor(bool value) {
    final updated = _settings.copyWith(useSystemColor: value);
    setState(() => _settings = updated);
    unawaited(_persist(updated));
  }

  /// Modo experimental Liquid Glass (v9).
  void _updateGlassMode(bool value) {
    final updated = _settings.copyWith(glassMode: value);
    setState(() => _settings = updated);
    unawaited(_persist(updated));
  }

  @override
  Widget build(BuildContext context) {
    if (!_settingsLoaded) {
      return const _AppSplash();
    }

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final useSystem = _settings.useSystemColor;
        return SettingsScope(
          themeMode: _settings.themeMode,
          seedColor: _settings.seedColor,
          amoled: _settings.amoled,
          useSystemColor: _settings.useSystemColor,
          glassMode: _settings.glassMode,
          onThemeModeChanged: _updateThemeMode,
          onSeedColorChanged: _updateSeedColor,
          onAmoledChanged: _updateAmoled,
          onUseSystemColorChanged: _updateUseSystemColor,
          onGlassModeChanged: _updateGlassMode,
          child: MaterialApp(
            title: 'Vitals',
            debugShowCheckedModeBanner: false,
            themeMode: _settings.themeMode,
            theme: AppTheme.light(
              seedColor: _settings.seedColor,
              dynamicScheme: useSystem ? lightDynamic : null,
              amoled: false,
            ),
            darkTheme: AppTheme.dark(
              seedColor: _settings.seedColor,
              dynamicScheme: useSystem ? darkDynamic : null,
              amoled: _settings.amoled,
            ),
            home: const AuthGate(),
          ),
        );
      },
    );
  }
}

/// Pantalla de arranque mientras se leen las preferencias del dispositivo.
class _AppSplash extends StatelessWidget {
  const _AppSplash();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

/// =====================================================================
/// PUERTA DE AUTENTICACIÓN (SESIÓN PERSISTENTE)
/// Si la persona ya se registró una vez, entra directo al Home sin volver
/// a pedir credenciales. Solo un cierre de sesión explícito vuelve al
/// registro, y en ese caso todos los contadores quedan en cero.
/// =====================================================================
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checkingSession = true;
  bool _hasAccount = false;
  UserProfile? _profile;

  /// Destino dentro de la puerta de acceso: bienvenida, registro o login.
  /// Antes se saltaba directo al registro y no habia forma de entrar a una
  /// cuenta ya creada desde ese mismo dispositivo.
  _AuthStage _stage = _AuthStage.welcome;

  /// Como volver al Home una vez autenticado, sea por registro o por login.
  Future<void> _completeAuth(UserProfile profile) async {
    await SessionStore.saveProfile(profile);
    if (profile.uid.isEmpty) {
      await SessionStore.saveSessionId(
        'local-${DateTime.now().microsecondsSinceEpoch}',
      );
    }
    await MetricsService.instance.load(profile);
    await _startBackgroundTracking(profile);
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _hasAccount = true;
      _stage = _AuthStage.welcome;
    });
  }

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  /// Reanuda la sesión guardada, sin pedir login de nuevo.
  Future<void> _restoreSession() async {
    final registered = await SessionStore.isRegistered();
    final profile = registered ? await SessionStore.loadProfile() : null;
    if (!mounted) return;

    if (profile != null) {
      await MetricsService.instance.load(profile);
      await _startBackgroundTracking(profile);
    }

    if (!mounted) return;
    setState(() {
      _hasAccount = registered;
      _profile = profile;
      _checkingSession = false;
    });
  }

  /// Pide los permisos estrictos del administrador de Android y enciende el
  /// seguimiento en segundo plano con los sensores de podómetro.
  Future<void> _startBackgroundTracking(UserProfile profile) async {
    await SystemPermissionService.requestSensorPermissions();
    final allowed = await NotificationService.requestPermission();
    if (allowed) {
      // Con el permiso concedido, (re)programa los recordatorios diarios:
      // así también se recuperan tras reiniciar el teléfono o cancelar la
      // alarma desde el sistema.
      await ReminderService.syncAll();
    }
    await BackgroundService.enableWithoutRestrictions(
      dailyGoal: profile.dailyGoal,
      weeklyGoal: profile.weeklyGoal,
      monthlyGoal: profile.monthlyGoal,
    );
  }

  Future<void> _handleSignOut() async {
    await BackgroundService.stop();
    await FirebaseService.signOut();
    await MetricsService.instance.resetAll();
    await SessionStore.clear();
    if (!mounted) return;
    setState(() {
      _profile = null;
      _hasAccount = false;
      _stage = _AuthStage.welcome;
    });
  }

  /// Vuelve a la pantalla de bienvenida (Crear cuenta / Ya tengo cuenta).
  void _goToWelcome() => setState(() => _stage = _AuthStage.welcome);

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const _SessionSplash();
    }
    if (!_hasAccount) {
      return switch (_stage) {
        _AuthStage.welcome => WelcomeScreen(
          onLogin: () => setState(() => _stage = _AuthStage.login),
          onCreateAccount: () => setState(() => _stage = _AuthStage.register),
        ),
        _AuthStage.register => RegisterScreen(
          onRegistered: _completeAuth,
          onBack: _goToWelcome,
        ),
        _AuthStage.login => LoginScreen(
          onAuthenticated: _completeAuth,
          onCreateAccount: () => setState(() => _stage = _AuthStage.register),
          onBack: _goToWelcome,
        ),
      };
    }
    return HomeModule(
      key: const ValueKey('home'),
      profile: _profile,
      onSignOut: _handleSignOut,
    );
  }
}

/// Etapas de la puerta de autenticacion.
enum _AuthStage { welcome, register, login }

/// Pantalla breve mientras se reanuda la sesión guardada.
class _SessionSplash extends StatelessWidget {
  const _SessionSplash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
