import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Verificación de identidad con la biometría del dispositivo (huella
/// dactilar o rostro) mediante BiometricPrompt de AndroidX. Todos los
/// métodos toleran fallos: si el hardware o el plugin no responden, la
/// app simplemente no ofrece el desbloqueo rápido.
class BiometricService {
  BiometricService._();

  static final LocalAuthentication _auth = LocalAuthentication();

  /// ¿Este dispositivo puede verificar con biometría ahora mismo?
  /// Requiere sensor compatible y biometría enrolada.
  static Future<bool> isAvailable() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      return await _auth.canCheckBiometrics;
    } catch (error) {
      debugPrint('Biometría no disponible: $error');
      return false;
    }
  }

  /// Muestra el diálogo del sistema y devuelve true si la persona pasó
  /// la verificación. Con [biometricOnly] nunca se cae al PIN del sistema:
  /// la verificación es estrictamente con huella/rostro.
  static Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } catch (error) {
      debugPrint('Verificación biométrica fallida: $error');
      return false;
    }
  }
}
