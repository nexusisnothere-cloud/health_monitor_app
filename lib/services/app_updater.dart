import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../services/update_service.dart';

/// Como va la descarga del APK.
enum DownloadPhase { idle, downloading, installing, done, failed }

/// Resultado de intentar actualizar la app desde dentro.
class DownloadResult {
  const DownloadResult(this.ok, {this.message = ''});

  final bool ok;
  final String message;
}

/// Estado de la actualizacion, para que la interfaz pueda pintarlo.
class UpdateProgress {
  const UpdateProgress({
    this.phase = DownloadPhase.idle,
    this.received = 0,
    this.total = 0,
    this.message = '',
  });

  final DownloadPhase phase;
  final int received;
  final int total;
  final String message;

  /// Fraccion descargada entre 0 y 1 (0 si se desconoce el total).
  double get fraction {
    if (total <= 0) return 0;
    final value = received / total;
    return value.clamp(0.0, 1.0);
  }

  int get percent => (fraction * 100).round();

  bool get isWorking =>
      phase == DownloadPhase.downloading || phase == DownloadPhase.installing;

  UpdateProgress copyWith({
    DownloadPhase? phase,
    int? received,
    int? total,
    String? message,
  }) {
    return UpdateProgress(
      phase: phase ?? this.phase,
      received: received ?? this.received,
      total: total ?? this.total,
      message: message ?? this.message,
    );
  }
}

/// Descarga el APK de la release y lo entrega al instalador de Android.
///
/// Cadena completa de la actualizacion dentro de la app:
/// 1. Descarga el APK en la cache de la app.
/// 2. Lo comparte con el instalador del sistema via FileProvider.
/// 3. Android muestra su propio dialogo y la persona confirma.
///
/// Android no permite instalar en silencio a una app normal: siempre aparece
/// el dialogo del sistema. Ese dialogo es intencional y es lo que protege
/// contra instalaciones sin consentimiento.
class AppUpdater {
  AppUpdater._();

  static const MethodChannel _channel = MethodChannel(
    'health_monitor_app/updater',
  );

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  /// El enlace de la release debe apuntar a un .apk; si apunta a la pagina
  /// de GitHub no hay nada que descargar.
  static bool canDownload(AppRelease release) {
    final url = release.url;
    if (url == null || url.isEmpty) return false;
    return url.toLowerCase().contains('.apk');
  }

  /// Carpeta nativa donde se guardan los APKs descargados.
  static Future<Directory?> _apkDir() async {
    try {
      final path = await _channel.invokeMethod<String>('getApkDir');
      if (path == null || path.isEmpty) return null;
      final dir = Directory(path);
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (error) {
      debugPrint('No se pudo resolver la carpeta de APKs: $error');
      return null;
    }
  }

  /// ¿Se puede instalar sin volver a ajustes?
  static Future<bool> canInstall() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
    } catch (error) {
      return false;
    }
  }

  /// Abre los ajustes de "instalar apps desconocidas".
  static Future<void> openInstallSettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('openInstallSettings');
    } catch (error) {
      debugPrint('No se pudo abrir los ajustes de instalacion: $error');
    }
  }

  /// Descarga e instala [release], informando del avance por [onProgress].
  static Future<DownloadResult> downloadAndInstall(
    AppRelease release, {
    void Function(UpdateProgress progress)? onProgress,
  }) async {
    if (!isSupported) {
      return const DownloadResult(
        false,
        message: 'Solo disponible en Android.',
      );
    }
    if (!canDownload(release)) {
      return const DownloadResult(
        false,
        message: 'La release no tiene un APK adjunto para descargar.',
      );
    }

    final dir = await _apkDir();
    if (dir == null) {
      return const DownloadResult(
        false,
        message: 'No se pudo preparar el almacenamiento del APK.',
      );
    }

    final file = File('${dir.path}/vitals-${release.version}.apk');

    try {
      onProgress?.call(const UpdateProgress(phase: DownloadPhase.downloading));

      final request = http.Request('GET', Uri.parse(release.url!));
      final response = await http.Client()
          .send(request)
          .timeout(const Duration(minutes: 5));

      if (response.statusCode != 200) {
        return DownloadResult(
          false,
          message: 'La descarga fallo (HTTP ${response.statusCode}).',
        );
      }

      final total = response.contentLength ?? 0;
      var received = 0;
      final sink = file.openWrite();
      await for (final chunk in response.stream) {
        received += chunk.length;
        sink.add(chunk);
        onProgress?.call(
          UpdateProgress(
            phase: DownloadPhase.downloading,
            received: received,
            total: total,
          ),
        );
      }
      await sink.flush();
      await sink.close();
    } catch (error) {
      debugPrint('Descarga del APK fallida: $error');
      return DownloadResult(
        false,
        message: 'No se pudo descargar la actualizacion.',
      );
    }

    // La descarga tiene que traer algo; un APK vacio rompe el instalador.
    if (!await file.exists() || await file.length() == 0) {
      return const DownloadResult(
        false,
        message: 'El archivo descargado esta vacio.',
      );
    }

    onProgress?.call(const UpdateProgress(phase: DownloadPhase.installing));

    if (!await canInstall()) {
      return const DownloadResult(
        false,
        message:
            'Falta permitir que Vitals instale actualizaciones. '
            'Activa el permiso en los ajustes que se abriran.',
      );
    }

    try {
      await _channel.invokeMethod<void>('installApk', {'path': file.path});
    } on PlatformException catch (error) {
      return DownloadResult(
        false,
        message: error.message ?? 'Android rechazo la instalacion.',
      );
    }

    onProgress?.call(const UpdateProgress(phase: DownloadPhase.done));
    return const DownloadResult(true);
  }
}
