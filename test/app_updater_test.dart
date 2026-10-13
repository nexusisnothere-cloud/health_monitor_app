import 'package:flutter_test/flutter_test.dart';
import 'package:vitals/services/app_updater.dart';
import 'package:vitals/services/update_service.dart';

/// Actualizacion dentro de la app: cuando se puede descargar y como se
/// reporta el avance.
void main() {
  AppRelease release({
    String version = '0.0.11',
    String? url,
  }) => AppRelease(
    version: version,
    url: url,
    notes: 'Correcciones',
  );

  group('canDownload', () {
    test('acepta un enlace directo a APK', () {
      final target = release(
        url: 'https://github.com/o/r/releases/download/v0.0.11/app.apk',
      );
      expect(AppUpdater.canDownload(target), isTrue);
    });

    test('no acepta la pagina de la release', () {
      // Es lo que devuelve GitHub cuando no hay assets adjuntos.
      final page = release(
        url: 'https://github.com/o/r/releases/tag/v0.0.11',
      );
      expect(AppUpdater.canDownload(page), isFalse);
    });

    test('sin enlace no hay nada que descargar', () {
      expect(AppUpdater.canDownload(release()), isFalse);
    });
  });

  group('UpdateProgress', () {
    test('la fraccion se calcula del total conocido', () {
      const half = UpdateProgress(
        phase: DownloadPhase.downloading,
        received: 50,
        total: 100,
      );
      expect(half.fraction, 0.5);
      expect(half.percent, 50);
    });

    test('sin total conocido no inventa un porcentaje', () {
      const unknown = UpdateProgress(
        phase: DownloadPhase.downloading,
        received: 50,
      );
      expect(unknown.total, 0);
      expect(unknown.fraction, 0);
      expect(unknown.percent, 0);
    });

    test('la fraccion nunca se sale de 0..1', () {
      const weird = UpdateProgress(
        phase: DownloadPhase.downloading,
        received: 500,
        total: 100,
      );
      expect(weird.fraction, 1.0);
      expect(weird.percent, 100);
    });

    test('solo descargar e instalar cuentan como trabajo', () {
      const idle = UpdateProgress();
      const done = UpdateProgress(phase: DownloadPhase.done);
      const failed = UpdateProgress(phase: DownloadPhase.failed);
      const downloading = UpdateProgress(phase: DownloadPhase.downloading);
      const installing = UpdateProgress(phase: DownloadPhase.installing);

      expect(idle.isWorking, isFalse);
      expect(done.isWorking, isFalse);
      expect(failed.isWorking, isFalse);
      expect(downloading.isWorking, isTrue);
      expect(installing.isWorking, isTrue);
    });
  });

  group('DownloadResult', () {
    test('el exito no lleva mensaje de error', () {
      const ok = DownloadResult(true);
      expect(ok.ok, isTrue);
      expect(ok.message, isEmpty);
    });

    test('el fallo explica el motivo', () {
      const bad = DownloadResult(false, message: 'sin conexion');
      expect(bad.ok, isFalse);
      expect(bad.message, 'sin conexion');
    });
  });
}
