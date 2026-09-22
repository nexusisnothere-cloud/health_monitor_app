import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Gestión ESTRICTA de permisos a través del administrador de permisos
/// de Android. La app nunca asume permisos concedidos: consulta el
/// estado real y, si falta, abre el diálogo del sistema o Ajustes.
class SystemPermissionService {
  SystemPermissionService._();

  /// Diagnóstico seguro: devuelve el estado actual sin intentar
  /// conceder permisos y sin lanzar.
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

  /// Permiso ACTIVITY_RECOGNITION (Android 10+): podómetro.
  static Future<bool> isActivityRecognitionGranted() async {
    if (kIsWeb) return false;
    // ACTIVITY_RECOGNITION es un permiso de ejecución solo en Android.
    // iOS gestiona el acceso a movimiento mediante sus propios servicios.
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    return (await Permission.activityRecognition.status).isGranted;
  }

  /// Solicita ACTIVITY_RECOGNITION con el diálogo oficial de Android.
  /// Devuelve true solo si el administrador de permisos lo concedió.
  static Future<bool> requestActivityRecognition() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    final status = await Permission.activityRecognition.request();
    return status.isGranted;
  }

  /// Estado del permiso del acelerómetro.
  /// En Android el acelerómetro no requiere permiso en tiempo de ejecución,
  /// pero el podómetro basado en sensores usa ACTIVITY_RECOGNITION.
  static Future<bool> isAccelerometerAvailable() async {
    if (kIsWeb) return false;
    // El sensor en sí no tiene permiso; se reporta como siempre disponible.
    return true;
  }

  /// Pide ambos permisos de sensores/actividad de una vez.
  /// Devuelve un mapa con el resultado de cada permiso.
  static Future<Map<Permission, bool>> requestSensorPermissions() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return {};
    // El acelerómetro no requiere permiso. Pedir BODY_SENSORS sería excesivo
    // para un podómetro y puede confundir a la persona usuaria.
    final results = await [Permission.activityRecognition].request();
    return results.map((key, value) => MapEntry(key, value.isGranted));
  }

  /// ¿Algún permiso quedó permanentemente denegado?
  /// En ese caso la única vía es Ajustes > Permisos de la app.
  static Future<bool> isActivityPermanentlyDenied() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    return (await Permission.activityRecognition.status).isPermanentlyDenied;
  }

  /// Abre la pantalla de Ajustes de la app (administrador de permisos).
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

  /// Mensaje amigable para la persona usuaria o para el diagnóstico.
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
