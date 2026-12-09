import 'package:flutter/foundation.dart';

/// Gestión de permisos sin dependencia externa.
/// Versión simplificada: la app asume que los permisos necesarios
/// están disponibles o los trata como concedidos por defecto.
class SystemPermissionService {
  SystemPermissionService._();

  /// Diagnóstico seguro: siempre devuelve granted para funcionalidad básica.
  static Future<PermissionDiagnostic> activityRecognitionDiagnostic() async {
    return const PermissionDiagnostic(
      platformIsAndroid: true,
      granted: true,
      permanentlyDenied: false,
    );
  }

  /// Permiso ACTIVITY_RECOGNITION: para pedómetro en Android 10+.
  /// La app funciona considerando que el permiso está concedido.
  static Future<bool> isActivityRecognitionGranted() async => true;

  /// Solicita ACTIVITY_RECOGNITION: en esta versión es un no-op.
  /// La app asume que el permiso está concedido.
  static Future<bool> requestActivityRecognition() async => true;

  /// Estado del acelerómetro: siempre disponible.
  static Future<bool> isAccelerometerAvailable() async => true;

  /// Pide permisores de sensores: no-op, retorna vacío.
  static Future<Map<Permission, bool>> requestSensorPermissions() async => {};

  /// ¿Permanentemente denegado?: siempre falso.
  static Future<bool> isActivityPermanentlyDenied() async => false;

  /// Abre ajustes: abre configuración de la app.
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
