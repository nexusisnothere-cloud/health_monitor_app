import 'package:flutter_test/flutter_test.dart';
import 'package:vitals/firebase_service.dart';

/// Mensajes de error de Google Sign-In.
///
/// Regresion: el fallo 10 (DEVELOPER_ERROR) mostraba "revisa tu conexion a
/// internet", que es falso. Es un problema de configuracion en Firebase
/// Console y reintentar no lo arregla.
void main() {
  group('describeGoogleSignInError', () {
    test('el codigo 10 apunta a la huella no registrada', () {
      // Tal cual lo devuelve google_sign_in en Android.
      const error = 'PlatformException(sign_in_failed, i8: 10: , null, null)';
      final message = FirebaseService.describeGoogleSignInError(error);

      expect(message, isNot(contains('internet')));
      expect(message, contains('SHA-1'));
      expect(message, contains('Firebase'));
    });

    test('reconoce DEVELOPER_ERROR por nombre', () {
      final message = FirebaseService.describeGoogleSignInError(
        'PlatformException(DEVELOPER_ERROR, null, null, null)',
      );
      expect(message, contains('SHA-1'));
    });

    test('la cancelacion se distingue de un fallo', () {
      final message = FirebaseService.describeGoogleSignInError(
        'PlatformException(sign_in_failed, i8: 125:, null, null)',
      );
      expect(message, contains('cancelo'));
      expect(message, isNot(contains('SHA-1')));
    });

    test('sin detalles conocidos da un mensaje generico', () {
      final message = FirebaseService.describeGoogleSignInError(
        'Exception: algo raro',
      );
      expect(message, contains('Google'));
      expect(message, isNot(contains('SHA-1')));
    });
  });
}
