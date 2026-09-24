import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../models/user_profile.dart';
import 'database_service.dart';
import 'session_store.dart';
import '../firebase_service.dart';

/// Guarda y recupera el perfil de la persona usuaria.
///
/// Estrategia de tres capas, para que nunca se pierda informacion:
///  1. Almacenamiento local (sesion persistente, entra sin volver a loguearse).
///  2. Firestore (tiempo real y foto de perfil del usuario).
///  3. PostgreSQL de Firebase Data Connect (reportes y recomendaciones).
class FirebaseProfileService {
  FirebaseProfileService._();

  static final FirebaseProfileService instance = FirebaseProfileService._();

  /// Guarda el perfil en las tres capas disponibles.
  ///
  /// La foto se resuelve en dos pasos para que **siempre** cambie:
  ///  1. Se copia a una ruta propia de la app (visible al instante, sin red).
  ///  2. Si Firebase esta listo, se sube a Storage y se sustituye la ruta
  ///     local por la URL remota.
  /// Si la subida falla, la app conserva la copia local y muestra la foto
  /// nueva en lugar de fallar en silencio como antes.
  Future<UserProfile> save(UserProfile profile, {File? photo}) async {
    var result = await _keepSavedGoals(profile);
    String? cloudPhotoUrl;

    if (photo != null) {
      final prepared =
          await _prepareProfileImage(photo) ?? await _fallbackToFile(photo);
      if (prepared == null) {
        throw StateError(
          'No se pudo leer la foto seleccionada. Elige otra imagen.',
        );
      }

      final local = await _persistLocalCopy(prepared, profile.uid);
      if (local != null) {
        result = result.copyWith(fotoPerfilUrl: local.path);
      }

      if (FirebaseService.isReady) {
        try {
          final url = await FirebaseService.uploadProfilePhoto(prepared);
          if (url.isNotEmpty) {
            cloudPhotoUrl = url;
            result = result.copyWith(fotoPerfilUrl: url);
          }
        } catch (error) {
          debugPrint('Perfil: la foto quedo solo en el dispositivo: $error');
          if (local == null) rethrow;
        }
      } else if (local == null) {
        throw StateError(
          'No se pudo guardar la foto en este dispositivo. Intenta de nuevo.',
        );
      }

      await _maybeDelete(prepared);
    }

    await SessionStore.saveProfile(result);
    await _saveToFirestore(result, cloudPhotoUrl: cloudPhotoUrl);
    await DatabaseService.instance.upsertProfile(result);
    return result;
  }

  /// Conserva las metas ya guardadas cuando el perfil entrante solo trae los
  /// valores por defecto.
  ///
  /// Al volver a registrar la misma cuenta el formulario reconstruye el perfil
  /// sin metas, y estas volverian a su valor por defecto. Aqui se reutilizan
  /// las que ya estaban guardadas para esa misma cuenta.
  static Future<UserProfile> _keepSavedGoals(UserProfile incoming) async {
    final incomingIsDefault =
        incoming.dailyGoal == AppConfig.defaultDailyGoal &&
            incoming.weeklyGoal == AppConfig.defaultWeeklyGoal &&
            incoming.monthlyGoal == AppConfig.defaultMonthlyGoal;
    // Las cuentas locales (sin uid) no se mezclan entre si: cada registro
    // local debe empezar con sus propios valores.
    if (!incomingIsDefault || incoming.uid.isEmpty) return incoming;

    final previous = await SessionStore.loadProfile();
    if (previous == null || previous.uid != incoming.uid) return incoming;

    final previousHasOwnGoals =
        previous.dailyGoal != AppConfig.defaultDailyGoal ||
            previous.weeklyGoal != AppConfig.defaultWeeklyGoal ||
            previous.monthlyGoal != AppConfig.defaultMonthlyGoal;
    if (!previousHasOwnGoals) return incoming;

    return incoming.copyWith(
      dailyGoal: previous.dailyGoal,
      weeklyGoal: previous.weeklyGoal,
      monthlyGoal: previous.monthlyGoal,
      waterGoalLiters: previous.waterGoalLiters,
      sleepGoalMinutes: previous.sleepGoalMinutes,
    );
  }

  /// Copia la foto elegida a una ruta estable de la app con nombre unico.
  ///
  /// El nombre incluye la marca de tiempo para que Flutter no reutilice la
  /// imagen en cache y el cambio se vea al instante. Tambien limpia las
  /// copias anteriores del mismo usuario para no llenar el almacenamiento.
  static Future<File?> _persistLocalCopy(File source, String uid) async {
    try {
      final parent = source.parent;
      final ext = _imageMimeType(source.path) == null
          ? '.jpg'
          : _extensionFor(source.path);
      final owner = uid.isEmpty ? 'local' : uid;
      final target = File(
        '${parent.path}/profile_photo_${owner}_'
        '${DateTime.now().millisecondsSinceEpoch}$ext',
      );
      final copy = await source.copy(target.path);
      await _cleanupLocalCopies(parent, owner, keep: copy.path);
      return copy;
    } catch (error) {
      debugPrint('Perfil: no se pudo guardar copia local de la foto: $error');
      return null;
    }
  }

  /// Borra copias locales anteriores para liberar espacio.
  static Future<void> _cleanupLocalCopies(
    Directory dir,
    String owner, {
    required String keep,
  }) async {
    try {
      final prefix = 'profile_photo_${owner}_';
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (!name.startsWith(prefix) || entity.path == keep) continue;
        await entity.delete();
      }
    } catch (_) {
      // Limpieza best-effort: nunca debe romper el guardado del perfil.
    }
  }

  /// Recupera el perfil: primero la nube y, si no hay red, la copia local.
  ///
  /// Si la nube todavia no tiene foto (por ejemplo, porque se subio mientras
  /// el dispositivo estaba sin conexion) se conserva la foto local ya elegida
  /// en lugar de borrarla.
  Future<UserProfile?> restore() async {
    final local = await SessionStore.loadProfile();
    if (!FirebaseService.isReady) return local;

    final remote = await FirebaseService.fetchProfile();
    if (remote == null) return local;

    var profile = UserProfile.fromMap(remote);
    final localPhoto = local?.fotoPerfilUrl ?? '';
    if (profile.fotoPerfilUrl.isEmpty &&
        localPhoto.isNotEmpty &&
        !localPhoto.startsWith('http') &&
        await File(localPhoto).exists()) {
      profile = profile.copyWith(fotoPerfilUrl: localPhoto);
    }
    // Las metas se escriben tambien en la nube (ver
    // MetricsService.updateGoals), pero la copia local es la que refleja la
    // ultima accion de la persona en este dispositivo.
    //
    // Se comprueba la *presencia* de las claves y no su valor: al leer un
    // documento sin metas, UserProfile.fromMap devuelve la meta por defecto
    // (nunca 0), asi que comparar con <= 0 no detectaba nada y la meta
    // recien guardada "volvia" al valor antiguo o por defecto.
    if (local != null) {
      final remoteHasGoals = remote.containsKey('dailyGoal') ||
          remote.containsKey('weeklyGoal') ||
          remote.containsKey('monthlyGoal');
      final localHasOwnGoals =
          local.dailyGoal != AppConfig.defaultDailyGoal ||
              local.weeklyGoal != AppConfig.defaultWeeklyGoal ||
              local.monthlyGoal != AppConfig.defaultMonthlyGoal;
      if (!remoteHasGoals || localHasOwnGoals) {
        profile = profile.copyWith(
          dailyGoal: local.dailyGoal,
          weeklyGoal: local.weeklyGoal,
          monthlyGoal: local.monthlyGoal,
        );
      }
    }
    await SessionStore.saveProfile(profile);
    return profile;
  }

  /// Carga la foto seleccionada a Storage y devuelve una URL publica.
  ///
  /// La ultima barrera del flujo: si el archivo elegido no se puede leer, se
  /// lanza un error explicito para que la interfaz lo muestre en lugar de
  /// dejar la foto anterior sin avisar.
  Future<String?> uploadPhotoFile(File original) async {
    final source =
        await _prepareProfileImage(original) ?? await _fallbackToFile(original);
    if (source == null) {
      throw StateError('No se pudo leer la foto seleccionada.');
    }
    return FirebaseService.uploadProfilePhoto(source);
  }

  /// Extension de archivo normalizada, usada al guardar la copia local.
  static String _extensionFor(String path) {
    final name = path.split('/').where((p) => p.isNotEmpty).last;
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return '.jpg';
    return name.substring(dot).toLowerCase();
  }

  /// Devuelve un archivo local valido compatible con Storage.
  static Future<File?> _prepareProfileImage(File original) async {
    if (!await original.exists()) return null;
    final mime = _imageMimeType(original.path);
    if (mime != null && _isProfileImageMime(mime)) return original;
    if (mime == null || _isImageMime(mime)) {
      return _tryConvertToProfileJpeg(original);
    }
    return null;
  }

  /// Intenta convertir la imagen en un archivo JPEG del perfil.
  static Future<File?> _tryConvertToProfileJpeg(File original) async {
    final lower = original.path.toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      final targetPath = '${original.path}.profile.jpg';
      final target = File(targetPath);
      await original.copy(targetPath);
      return target;
    }
    return null;
  }

  /// Copia de respaldo cuando la conversion previa no aplico.
  static Future<File?> _fallbackToFile(File original) async {
    try {
      final targetPath = '${original.path}.profile.fallback.jpg';
      final target = File(targetPath);
      await original.copy(targetPath);
      return target;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _maybeDelete(File? file) async {
    if (file == null || !await file.exists()) return;
    try {
      await file.delete();
    } catch (_) {
      // Limpieza best-effort.
    }
  }

  static bool _isImageMime(String? mime) =>
      mime != null && mime.startsWith('image/');

  static bool _isProfileImageMime(String mime) {
    return [
      'image/jpeg',
      'image/png',
      'image/webp',
      'image/bmp',
      'image/gif',
    ].contains(mime.toLowerCase());
  }

  static String? _imageMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.bmp')) return 'image/bmp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
    return null;
  }

  /// Guarda el perfil en Firestore.
  ///
  /// [cloudPhotoUrl] solo se escribe cuando la foto ya vive en Storage: asi la
  /// nube nunca guarda rutas locales del dispositivo (que serian inservibles
  /// en otro telefono) y se conserva la URL remota anterior.
  Future<void> _saveToFirestore(
    UserProfile profile, {
    String? cloudPhotoUrl,
  }) async {
    if (!FirebaseService.isReady) return;
    final user = FirebaseService.currentUser;
    if (user == null) return;
    try {
      final data = profile.copyWith(uid: user.uid).toMap();
      if (cloudPhotoUrl == null || cloudPhotoUrl.isEmpty) {
        data.remove('fotoPerfil');
      } else {
        data['fotoPerfil'] = cloudPhotoUrl;
      }
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(data, SetOptions(merge: true));
    } catch (error) {
      debugPrint('Perfil: no se pudo guardar en Firestore: $error');
    }
  }

  /// Coleccion de usuarios para el panel de administracion.
  Future<List<UserProfile>> listUsersForAdmin() async {
    if (!FirebaseService.isCurrentUserAdmin) return const [];
    final raw = await FirebaseService.fetchAllUsersForAdmin();
    return raw.map(UserProfile.fromMap).toList();
  }

  /// Correo de la unica cuenta con rol de administrador.
  static String get adminEmail => AppConfig.adminEmail;
}
