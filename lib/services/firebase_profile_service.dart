import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../models/user_profile.dart';
import 'database_service.dart';
import 'session_store.dart';
import '../firebase_service.dart';

class FirebaseProfileService {
  FirebaseProfileService._();

  static final FirebaseProfileService instance = FirebaseProfileService._();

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

  static Future<UserProfile> _keepSavedGoals(UserProfile incoming) async {
    final incomingIsDefault =
        incoming.dailyGoal == AppConfig.defaultDailyGoal &&
            incoming.weeklyGoal == AppConfig.defaultWeeklyGoal &&
            incoming.monthlyGoal == AppConfig.defaultMonthlyGoal;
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
    }
  }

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

  Future<String?> uploadPhotoFile(File original) async {
    final source =
        await _prepareProfileImage(original) ?? await _fallbackToFile(original);
    if (source == null) {
      throw StateError('No se pudo leer la foto seleccionada.');
    }
    return FirebaseService.uploadProfilePhoto(source);
  }

  static String _extensionFor(String path) {
    final name = path.split('/').where((p) => p.isNotEmpty).last;
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return '.jpg';
    return name.substring(dot).toLowerCase();
  }

  static Future<File?> _prepareProfileImage(File original) async {
    if (!await original.exists()) return null;
    final mime = _imageMimeType(original.path);
    if (mime != null && _isProfileImageMime(mime)) return original;
    if (mime == null || _isImageMime(mime)) {
      return _tryConvertToProfileJpeg(original);
    }
    return null;
  }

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

  Future<List<UserProfile>> listUsersForAdmin() async {
    if (!FirebaseService.isCurrentUserAdmin) return const [];
    final raw = await FirebaseService.fetchAllUsersForAdmin();
    return raw.map(UserProfile.fromMap).toList();
  }

  static String get adminEmail => AppConfig.adminEmail;
}