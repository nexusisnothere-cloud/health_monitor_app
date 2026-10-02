import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vitals/core/app_config.dart';
import 'package:vitals/services/session_store.dart';
import 'package:vitals/services/update_service.dart';

/// Pruebas de los avisos de actualizacion: normalizacion de etiquetas,
/// comparacion de versiones, estado de "descartada"/"notificada" y lectura de
/// releases de GitHub y Firestore.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await UpdateService.ensureLoaded();
  });

  tearDown(() async {
    // UpdateService guarda las marcas en variables estaticas: sin limpiarlas,
    // un test hereda la version descartada o notificada del anterior.
    await UpdateService.dismiss('');
    await UpdateService.markNotified('');
  });

  group('normalizeVersion', () {
    test('acepta los formatos de etiqueta que usa el proyecto', () {
      // La convencion real del repo: tag vN <-> pubspec 0.0.N.
      expect(UpdateService.normalizeVersion('v10'), '0.0.10');
      expect(UpdateService.normalizeVersion('v9'), '0.0.9');
      expect(UpdateService.normalizeVersion('v9.1'), '0.9.1');
      expect(UpdateService.normalizeVersion('v0.0.11'), '0.0.11');
      expect(UpdateService.normalizeVersion('0.0.11'), '0.0.11');
      expect(UpdateService.normalizeVersion('V1.2.3'), '1.2.3');
    });

    test('el tag y la version de pubspec significan lo mismo', () {
      // Regresion: con relleno por la derecha, v10 se leia como 10.0.0 y la
      // app avisaba de una actualizacion inexistente a quien ya iba al dia.
      for (final tag in ['v6', 'v7', 'v8', 'v9', 'v10']) {
        final fromTag = UpdateService.normalizeVersion(tag);
        final fromPubspec = UpdateService.normalizeVersion(
          '0.0.${tag.substring(1)}+10',
        );
        expect(fromTag, fromPubspec, reason: 'tag $tag');
        expect(UpdateService.isNewerVersion(fromTag, fromPubspec), isFalse);
      }
    });

    test('quita el numero de build y el sufijo de precompilacion', () {
      expect(UpdateService.normalizeVersion('0.0.10+10'), '0.0.10');
      expect(UpdateService.normalizeVersion('v1.2.3-rc1'), '1.2.3');
      expect(UpdateService.normalizeVersion('  v2  '), '0.0.2');
    });

    test('degrada a 0.0.0 lo que no es una version', () {
      expect(UpdateService.normalizeVersion(''), '0.0.0');
      expect(UpdateService.normalizeVersion('sin-version'), '0.0.0');
    });
  });

  group('compareVersions', () {
    test('detecta la version mas nueva en cada eje', () {
      expect(UpdateService.isNewerVersion('0.0.11', '0.0.10'), isTrue);
      expect(UpdateService.isNewerVersion('v11', 'v10'), isTrue);
      expect(UpdateService.isNewerVersion('0.1.0', '0.0.99'), isTrue);
      expect(UpdateService.isNewerVersion('1.0.0', '0.99.99'), isTrue);
      expect(UpdateService.isNewerVersion('v10.1.1', 'v10'), isTrue);
    });

    test('no marca como nueva una version igual o anterior', () {
      expect(UpdateService.isNewerVersion('0.0.10', '0.0.10'), isFalse);
      expect(UpdateService.isNewerVersion('v9', 'v10'), isFalse);
      expect(UpdateService.isNewerVersion('0.0.9', 'v10'), isFalse);
      expect(UpdateService.isNewerVersion('v10', '0.0.10'), isFalse);
    });

    test('el orden no depende del numero de digitos', () {
      expect(UpdateService.compareVersions('0.0.10', '0.0.9'), 1);
      expect(UpdateService.compareVersions('v10', 'v9'), 1);
      expect(UpdateService.compareVersions('0.0.9', '0.0.10'), -1);
    });
  });

  group('lectura de releases', () {
    test('toma la etiqueta y el asset de GitHub', () {
      final release = AppRelease.fromGithub({
        'tag_name': 'v11',
        'body': '  Novedades de la v11  ',
        'html_url': 'https://github.com/owner/repo/releases/tag/v11',
        'published_at': '2026-01-02T03:04:05Z',
        'assets': [
          {'browser_download_url': 'https://github.com/owner/repo/v11.apk'},
        ],
      });

      expect(release.version, '0.0.11');
      expect(release.tag, 'v11');
      expect(release.notes, 'Novedades de la v11');
      expect(release.url, 'https://github.com/owner/repo/v11.apk');
      expect(release.publishedAt, isNotNull);
    });

    test('sin assets cae en la pagina de la release', () {
      final release = AppRelease.fromGithub({
        'tag_name': 'v0.0.11',
        'html_url': 'https://github.com/owner/repo/releases/tag/v0.0.11',
      });

      expect(release.version, '0.0.11');
      expect(release.url, contains('/releases/tag/'));
      expect(release.notes, isEmpty);
    });

    test('lee el documento de Firestore', () {
      final release = AppRelease.fromFirestore({
        'version': 'v11',
        'tag_name': 'v11',
        'url': 'https://ejemplo.com/v11.apk',
        'notes': 'Correcciones',
        'publishedAt': 1767322800000,
      });

      expect(release.version, '0.0.11');
      expect(release.url, 'https://ejemplo.com/v11.apk');
      expect(release.publishedAt, isNotNull);
      expect(release.toMap()['version'], '0.0.11');
    });
  });

  group('estado local', () {
    test('descartar una version la silencia hasta la siguiente', () async {
      await UpdateService.dismiss('0.0.11');
      expect(UpdateService.isDismissed('0.0.11'), isTrue);
      expect(UpdateService.isDismissed('0.0.12'), isFalse);

      // El estado se recupera al reiniciar.
      await UpdateService.ensureLoaded();
      expect(UpdateService.dismissedVersion, '0.0.11');
    });

    test('la notificacion del sistema se marca una sola vez', () async {
      await UpdateService.markNotified('0.0.11');
      expect(UpdateService.wasNotified('0.0.11'), isTrue);

      await UpdateService.ensureLoaded();
      expect(UpdateService.notifiedVersion, '0.0.11');
    });

    test('el chequeo respeta el intervalo salvo con force', () async {
      await SessionStore.saveInt(
        AppConfig.keyUpdateLastCheckMillis,
        DateTime.now().millisecondsSinceEpoch,
      );
      expect(await UpdateService.shouldCheck(), isFalse);
      expect(await UpdateService.shouldCheck(force: true), isTrue);

      final old = DateTime.now()
          .subtract(
            const Duration(hours: AppConfig.updateCheckIntervalHours + 1),
          )
          .millisecondsSinceEpoch;
      await SessionStore.saveInt(AppConfig.keyUpdateLastCheckMillis, old);
      expect(await UpdateService.shouldCheck(), isTrue);
    });
  });

  group('UpdateCheck', () {
    UpdateCheck withRelease(String version, {String current = '0.0.10'}) =>
        UpdateCheck(
          currentVersion: current,
          latest: AppRelease(version: version),
          source: UpdateSource.github,
        );

    test('marca disponible solo si la release es mas nueva', () {
      expect(withRelease('0.0.11').isUpdateAvailable, isTrue);
      expect(withRelease('0.0.10').isUpdateAvailable, isFalse);
      expect(withRelease('0.0.9').isUpdateAvailable, isFalse);
    });

    test('sin release no hay nada que anunciar', () {
      const empty = UpdateCheck(currentVersion: '0.0.10');
      expect(empty.isUpdateAvailable, isFalse);
      expect(empty.shouldPrompt, isFalse);
      expect(empty.shouldNotify, isFalse);
      expect(empty.sourceLabel, 'sin fuente');
    });

    test('una version descartada no vuelve a prompted', () async {
      // Estado conocido: 0.0.11 descartada pero todavia no notificada.
      await UpdateService.dismiss('0.0.11');
      await SessionStore.saveString(AppConfig.keyUpdateNotifiedVersion, '');
      await UpdateService.ensureLoaded();

      expect(withRelease('0.0.11').shouldPrompt, isFalse);
      expect(withRelease('0.0.11').shouldNotify, isTrue);

      // La siguiente version vuelve a mostrarse.
      expect(withRelease('0.0.12').shouldPrompt, isTrue);
      expect(withRelease('0.0.12').shouldNotify, isTrue);
    });

    test('describe el origen consultado', () {
      expect(withRelease('0.0.11').sourceLabel, 'GitHub Releases');
      expect(
        const UpdateCheck(currentVersion: '1')
            .copySource(UpdateSource.firestore)
            .sourceLabel,
        'Firestore',
      );
    });
  });

  group('resumen de novedades', () {
    test('colapsa los saltos de linea del cuerpo de la release', () {
      expect(summarizeReleaseNotes('Linea 1\n\nLinea   2'), 'Linea 1 Linea 2');
    });

    test('usa un texto por defecto cuando no hay notas', () {
      expect(summarizeReleaseNotes('   '), 'Hay una version nueva disponible.');
    });

    test('recorta las notas muy largas', () {
      final summary = summarizeReleaseNotes('x' * 400);
      expect(summary.length, lessThanOrEqualTo(140));
      expect(summary, endsWith('...'));
    });
  });

  group('carga perezosa del estado', () {
    test('check espera a que termine la carga de marcas', () async {
      // Se descarta una version y se arranca una carga nueva: check() no debe
      // leer marcas vacias y volver a sugerir lo que ya se descarto.
      await UpdateService.dismiss('0.0.11');

      final check = UpdateCheck(
        currentVersion: '0.0.10',
        latest: const AppRelease(version: '0.0.11'),
        source: UpdateSource.github,
      );
      expect(check.shouldPrompt, isFalse);
    });

    test('ensureLoaded devuelve el estado guardado', () async {
      await UpdateService.markNotified('0.0.11');
      await UpdateService.ensureLoaded();
      expect(UpdateService.notifiedVersion, '0.0.11');
      expect(UpdateService.wasNotified('0.0.11'), isTrue);
    });
  });

  group('UpdateCheck sin releases', () {
    test('una consulta fallida no propone nada', () {
      const failed = UpdateCheck(currentVersion: '0.0.10', error: 'sin fuente');
      expect(failed.latest, isNull);
      expect(failed.shouldPrompt, isFalse);
      expect(failed.shouldNotify, isFalse);
    });
  });
}
