import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:material_ui/material_ui.dart';

import '../../../core/motion.dart';
import '../../../models/user_profile.dart';
import '../../../services/firebase_profile_service.dart';
import '../../../services/metrics_service.dart';
import '../../../widgets/expressive_field.dart';
import '../../../widgets/stat_tile.dart';

/// Perfil de la persona: foto, datos guardados y estadísticas en cero
/// cuando la cuenta es nueva.
class ProfileSection extends StatefulWidget {
  const ProfileSection({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends State<ProfileSection> {
  bool _savingPhoto = false;
  String? _photoError;

  /// Se incrementa tras cada cambio de foto.
  ///
  /// La ruta en Storage siempre es la misma (`profile.jpg`), asi que Flutter
  /// reutilizaba la imagen anterior desde su cache en memoria y parecia que el
  /// cambio "no se aplicaba". Este contador se añade a la URL solo para
  /// mostrarla, forzando una descarga nueva.
  int _photoVersion = 0;

  Future<void> _changePhoto() async {
    // En dispositivos Android es comun que el servidor de seleccion de
    // imagenes devuelva rutas validas solo dentro de la session del selector
    // y volver a invalidarlas antes de que esta app complete la subida.
    // El servicio de perfil ahora prepara una copia local antes de subir,
    // asi que seguimos permitiendo galeria y camara en el selector global.
    final source = await _showMediaPicker();
    if (source == null) {
      return;
    }

    setState(() {
      _savingPhoto = true;
      _photoError = null;
    });

    try {
      // Se parte del perfil vivo (con las metas ya guardadas) y no de la
      // instantánea inicial del widget: guardar la foto no debe revertir las
      // metas que la persona acaba de configurar.
      final base = MetricsService.instance.isLoaded
          ? MetricsService.instance.profile
          : widget.profile;
      final previous = base.fotoPerfilUrl;
      final saved = await FirebaseProfileService.instance.save(
        base,
        photo: source,
      );
      await MetricsService.instance.load(saved);
      if (!mounted) return;
      setState(() {
        // Fuerza a repintar el avatar con la foto nueva.
        _photoVersion++;
      });
      _evictCachedImage(previous);
      _evictCachedImage(saved.fotoPerfilUrl);
    } on FirebaseException catch (error) {
      setState(() => _photoError = _humanReadableFirebaseError(error));
    } catch (error) {
      if (error is UnsupportedError || error.toString().contains('formato')) {
        setState(() =>
            _photoError =
                'La imagen seleccionada no es compatible. Elige otra.');
      } else {
        debugPrint('Perfil: no se pudo actualizar la foto: $error');
        setState(() => _photoError = 'No se pudo cambiar la foto.');
      }
    } finally {
      if (mounted) {
        setState(() => _savingPhoto = false);
      }
    }
  }

  /// Descarta de la cache la version anterior de la imagen.
  static void _evictCachedImage(String url) {
    if (!url.startsWith('http')) return;
    PaintingBinding.instance.imageCache.evict(NetworkImage(url));
  }

    /// Selector de multimedia basado en el file picker del sistema operativo.
  ///
  /// Ventajas frente al anterior `ImagePicker.gallery`:
  ///  - Abre la galería local del fabricante (Xiaomi Gallery, Oppo, etc.) y
  ///    Google Photos como una opción más entre las apps visualizadoras.
  ///  - Permite cambiar de tipo de medio (imagen, video, audio) sin tocar
  ///    este código: solo ajusta [allowedExtensions].
  ///  - No depende de que `ImagePicker` exponga un chooser limitado.
  Future<File?> _showMediaPicker() async {
    try {
      // file_picker v13: `pickFile` devuelve el archivo elegido (o null si se
      // canceló); no existe `withData` ni `.files` como en versiones previas.
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
      );
      final path = picked?.path;
      if (path == null || path.isEmpty) {
        return null; // el usuario canceló.
      }
      return File(path);
    } catch (error, stack) {
      debugPrint('Perfil: selector de multimedia fallo: $error\n$stack');
      setState(() => _photoError = 'No se pudo abrir la galeria.');
      return null;
    }
  }

  String _humanReadableFirebaseError(FirebaseException error) {
    switch (error.code) {
      case 'unauthorized':
        return 'Inicia sesion para guardar tu foto de perfil.';
      case 'aborted':
        return 'La subida se cancelo. Intenta de nuevo.';
      case 'storage/unauthorized':
      case 'storage/cancelled':
      case 'storage/quota-exceeded':
      case 'storage/cannot-backup':
        return 'No se pudo guardar la foto. Revisa tu conexion.';
      case 'invalid-data':
      case 'not-found':
      case 'permission-denied':
      case 'failed-precondition':
      case 'resource-exhausted':
      case 'invalid-argument':
      case 'unavailable':
      case 'internal':
      case 'deadline-exceeded':
      default:
        return 'No se pudo subir la foto a la nube.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = MetricsService.instance.profile.uid.isEmpty
        ? widget.profile
        : MetricsService.instance.profile;
    final metrics = MetricsService.instance;
    final theme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final photo = profile.fotoPerfilUrl;

    ImageProvider? image;
    if (photo.startsWith('http')) {
      // El sufijo ?v= evita que Flutter reuse la foto anterior de su cache.
      final separator = photo.contains('?') ? '&' : '?';
      image = NetworkImage('$photo${separator}v=$_photoVersion');
    } else if (photo.isNotEmpty) {
      image = FileImage(File(photo));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      children: [
        RevealIn(
          index: 0,
          child: SectionHeader(
            title: 'Tu perfil',
            subtitle: 'Datos de tu cuenta y foto guardada en la nube',
            icon: Icons.person_rounded,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PressableScale(
                onTap: _savingPhoto ? null : _changePhoto,
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: scheme.primaryContainer,
                  backgroundImage: image,
                  child: image == null
                      ? Icon(Icons.add_a_photo_rounded,
                          color: scheme.onPrimaryContainer)
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              if (_photoError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(_photoError!,
                      style: theme.bodySmall?.copyWith(
                          color: scheme.error, height: 1.2)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(child: Text(profile.displayName, style: theme.headlineSmall)),
        Center(
          child: Text(
            '${profile.genderLabel} · ${profile.edad} años'
            '${profile.isSenior ? ' · adulto mayor' : ''}',
            style: theme.bodyMedium,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.monitor_weight_rounded,
                label: 'Peso',
                value: profile.peso,
                decimals: 1,
                suffix: ' kg',
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                icon: Icons.height_rounded,
                label: 'Estatura',
                value: profile.estatura,
                decimals: 0,
                suffix: ' cm',
                color: scheme.tertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StatTile(
          icon: Icons.favorite_rounded,
          label: 'IMC',
          value: profile.imc,
          decimals: 1,
          color: scheme.secondary,
          caption: profile.condicionCronica,
        ),
        const SizedBox(height: 20),
        SectionHeader(
          title: 'Tus estadísticas',
          subtitle: 'Empiezan en 0 en una cuenta nueva',
          icon: Icons.insights_rounded,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.directions_walk_rounded,
                label: 'Pasos hoy',
                value: metrics.today.steps,
                color: profile.accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                icon: Icons.local_fire_department_rounded,
                label: 'Calorías',
                value: metrics.today.calories,
                color: Colors.deepOrange,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
