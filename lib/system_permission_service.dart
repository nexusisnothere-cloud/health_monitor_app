import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class SystemPermissionService {
  SystemPermissionService._();

  static Future<PermissionDiagnostic> activityRecognitionDiagnostic() async {
    try {
      final isAndroid = kIsWeb == false && defaultTargetPlatform == TargetPlatform.android;
      final granted = isAndroid
          ? (await Permission.activityRecognition.status).isGranted
          : true;
      return PermissionDiagnostic(
        platformIsAndroid: isAndroid,
        granted: granted,
        permanentlyDenied: isAndroid
            ? (await Permission.activityRecognition.status).isPermanentlyDenied
            : false,
      );
    } catch (error) {
      debugPrint('permiso diagnóstico: $error');
      return const PermissionDiagnostic(
        platformIsAndroid: false,
        granted: false,
        permanentlyDenied: false,
      );
    }
  }

  static Future<bool> isActivityRecognitionGranted() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    return (await Permission.activityRecognition.status).isGranted;
  }

  static Future<bool> requestActivityRecognition() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    final status = await Permission.activityRecognition.request();
    return status.isGranted;
  }

  static Future<bool> isAccelerometerAvailable() async {
    if (kIsWeb) return false;
    return true;
  }

  static Future<Map<Permission, bool>> requestSensorPermissions() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return {};
    final results = await [Permission.activityRecognition].request();
    return results.map((key, value) => MapEntry(key, value.isGranted));
  }

  static Future<bool> isActivityPermanentlyDenied() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    return (await Permission.activityRecognition.status).isPermanentlyDenied;
  }

  static Future<bool> openSettings() => openAppSettings();
}

class PermissionDiagnostic {
  final bool platformIsAndroid;
  final bool granted;
  final bool permanentlyDenied;
  final String? message;

  const PermissionDiagnostic({
    required this.platformIsAndroid,
    required this.granted,
    required this.permanentlyDenied,
    this.message,
  });

  String get friendlyMessage {
    if (platformIsAndroid) {
      if (permanentlyDenied) {
        return 'Permiso bloqueado. Ábrelo desde Ajustes > Permisos > Activity física.';
      }
      if (granted) {
        return 'Permiso concedido.';
      }
      return 'Permiso no concedido. Toca "Solicitar permiso" para abrir el diálogo oficial de Android.';
    }
    return 'No se pueden consultar permisos en esta plataforma.';
  }
}