import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/motion.dart';
import '../../models/user_profile.dart';
import '../../services/metrics_service.dart';
import '../../services/update_service.dart';
import '../../widgets/pill_nav_bar.dart';
import '../../widgets/update_notice.dart';
import 'sections/activity_section.dart';
import 'sections/health_section.dart';
import 'sections/home_section.dart';
import 'sections/profile_section.dart';
import 'sections/settings_section.dart';
import 'sections/sleep_section.dart';

/// Módulo principal: mantiene la sección activa y la píldora de navegación.
/// Las secciones se desbloquean según el perfil: el género femenino añade el
/// calendario menstrual y los 50 años o más añaden los cuidados de adulto
/// mayor (sin importar el género).
class HomeModule extends StatefulWidget {
  const HomeModule({super.key, this.profile, this.onSignOut});

  final UserProfile? profile;
  final Future<void> Function()? onSignOut;

  @override
  State<HomeModule> createState() => _HomeModuleState();
}

class _HomeModuleState extends State<HomeModule> {
  int _index = 0;
  UpdateCheck? _check;

  static const List<PillDestination> _destinations = [
    PillDestination(icon: Icons.home_rounded, label: 'Inicio'),
    PillDestination(icon: Icons.directions_run_rounded, label: 'Actividad'),
    PillDestination(icon: Icons.bedtime_rounded, label: 'Sueño'),
    PillDestination(icon: Icons.health_and_safety_rounded, label: 'Salud'),
    PillDestination(icon: Icons.person_rounded, label: 'Perfil'),
    PillDestination(icon: Icons.tune_rounded, label: 'Ajustes'),
  ];

  @override
  void initState() {
    super.initState();
    MetricsService.instance.addListener(_onMetricsChanged);
    unawaited(_checkForUpdates());
  }

  @override
  void dispose() {
    MetricsService.instance.removeListener(_onMetricsChanged);
    super.dispose();
  }

  void _onMetricsChanged() {
    if (mounted) setState(() {});
  }

  /// Perfil vivo de la sesión.
  ///
  /// Se prefiere la copia que mantiene [MetricsService] porque es la que se
  /// actualiza al guardar cambios (por ejemplo, una meta nueva); la propiedad
  /// [profile] del widget es la instantánea con la que arrancó la app y, si se
  /// usara, devolvería las metas antiguas y parecería que "se revierten".
  UserProfile get _profile => MetricsService.instance.isLoaded
      ? MetricsService.instance.profile
      : (widget.profile ?? MetricsService.instance.profile);

  void _onSignOut() {
    widget.onSignOut?.call();
  }

  /// Chequeo automatico al entrar en la pantalla principal.
  ///
  /// Respeta el intervalo de [AppConfig.updateCheckIntervalHours], avisa por
  /// notificacion del sistema una vez por version y deja el resultado en
  /// [_check] para que la banda de aviso pueda mostrarse.
  Future<void> _checkForUpdates() async {
    if (!await UpdateService.shouldCheck()) return;
    final result = await UpdateService.check();
    if (!mounted) return;
    setState(() => _check = result);
    await notifyAboutUpdate(result);
  }

  /// Chequeo manual desde Ajustes: siempre consulta las fuentes.
  Future<void> _onCheckUpdates() async {
    final result = await UpdateService.check(force: true);
    if (!mounted) return;
    setState(() => _check = result);

    final release = result.latest;
    if (release == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.error ?? 'No se pudo consultar la ultima version.',
          ),
        ),
      );
      return;
    }
    if (!result.isUpdateAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ya tienes la ultima version (v${release.version}).'),
        ),
      );
      return;
    }
    await notifyAboutUpdate(result);
    if (!mounted) return;
    await showUpdateDialog(context, check: result);
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final check = _check;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (check != null) UpdateBanner(check: check),
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.long1,
                switchInCurve: Motion.emphasizedDecelerate,
                switchOutCurve: Motion.emphasizedAccelerate,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.02),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey<int>(_index),
                  child: _buildSection(profile),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: PillNavBar(
        destinations: _destinations,
        currentIndex: _index,
        onSelect: (index) => setState(() => _index = index),
      ),
    );
  }

  Widget _buildSection(UserProfile profile) {
    switch (_index) {
      case 1:
        return ActivitySection(profile: profile);
      case 2:
        return SleepSection(profile: profile);
      case 3:
        return HealthSection(profile: profile);
      case 4:
        return ProfileSection(profile: profile);
      case 5:
        return SettingsSection(
          profile: profile,
          onSignOut: _onSignOut,
          onCheckUpdates: _onCheckUpdates,
        );
      default:
        return HomeSection(profile: profile);
    }
  }
}
