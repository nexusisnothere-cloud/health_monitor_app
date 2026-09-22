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
  Future<UserProfile> save(UserProfile profile, {File? photo}) async {
    var result = profile;

    if (photo != null && FirebaseService.isReady) {
      final url = await _uploadProfilePhotoSafely(photo);
      if (url != null) result = result.copyWith(fotoPerfilUrl: url);
    }

    await SessionStore.saveProfile(result);
    await _saveToFirestore(result);
    await DatabaseService.instance.upsertProfile(result);
    return result;
  }

  /// Recupera el perfil: primero la nube y, si no hay red, la copia local.
  Future<UserProfile?> restore() async {
    final local = await SessionStore.loadProfile();
    if (!FirebaseService.isReady) return local;

    final remote = await FirebaseService.fetchProfile();
    if (remote == null) return local;

    final profile = UserProfile.fromMap(remote);
    await SessionStore.saveProfile(profile);
    return profile;
  }

  /// Carga la foto seleccionada a Storage y devuelve una URL publica persistente.
  ///
  /// Usa una copia temporal en disco para evitar depender del archivo
  /// provisionado por [ImagePicker], que puede quedar invalido antes de
  /// completarse la subida en algunos dispositivos Android.
  Future<String?> _uploadProfilePhotoSafely(File original) async {
    final source =
        await _prepareProfileImage(original) ?? await _fallbackToFile(original);
    if (source == null) return null;

    try {
      final url = await FirebaseService.uploadProfilePhoto(source);
      await _maybeDelete(source);
      return url;
    } catch (error) {
      debugPrint('Perfil: fallo al subir la foto de perfil: $error');
      rethrow;
    }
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

  Future<void> _saveToFirestore(UserProfile profile) async {
    if (!FirebaseService.isReady) return;
    final user = FirebaseService.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
            profile.copyWith(uid: user.uid).toMap(),
            SetOptions(merge: true),
          );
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
