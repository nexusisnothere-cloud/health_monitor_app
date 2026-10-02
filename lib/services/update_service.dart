import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_config.dart';
import '../firebase_service.dart';
import 'session_store.dart';

/// Release publicada por el equipo: la nueva version que se anuncia.
class AppRelease {
  const AppRelease({
    required this.version,
    this.tag,
    this.url,
    this.notes = '',
    this.publishedAt,
  });

  /// Version normalizada tipo semver (`0.0.11`), sin `v` ni `+build`.
  final String version;

  /// Etiqueta original de git (`v11`), tal como la publico el equipo.
  final String? tag;

  /// Enlace de descarga (release de GitHub o APK).
  final String? url;

  /// Novedades escritas en la release.
  final String notes;

  final DateTime? publishedAt;

  /// Lee una release del JSON publico de la API de GitHub.
  factory AppRelease.fromGithub(Map<String, dynamic> json) {
    final tag = (json['tag_name'] as String?)?.trim();
    final assets = json['assets'];
    String? url;
    if (assets is List && assets.isNotEmpty) {
      final first = assets.first;
      if (first is Map<String, dynamic>) {
        url = first['browser_download_url'] as String?;
      }
    }
    return AppRelease(
      version: UpdateService.normalizeVersion(tag ?? ''),
      tag: tag,
      url: (url ?? json['html_url'] as String?)?.trim(),
      notes: (json['body'] as String?)?.trim() ?? '',
      publishedAt: DateTime.tryParse((json['published_at'] as String?) ?? ''),
    );
  }

  /// Lee una release del documento de Firestore `app_updates/latest`.
  factory AppRelease.fromFirestore(Map<String, dynamic> data) {
    final raw = ((data['version'] ?? data['tag_name']) as String?) ?? '';
    final millis = (data['publishedAt'] as num?)?.toInt();
    return AppRelease(
      version: UpdateService.normalizeVersion(raw),
      tag: (data['tag_name'] as String?)?.trim(),
      url: (data['url'] as String?)?.trim(),
      notes: (data['notes'] as String?)?.trim() ?? '',
      publishedAt: millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }

  Map<String, dynamic> toMap() => {
    'version': version,
    'tag': tag,
    'url': url,
    'notes': notes,
    'publishedAt': publishedAt?.millisecondsSinceEpoch,
  };
}

/// Procedencia de la informacion de version.
enum UpdateSource { github, firestore, none }

/// Novedades resumidas de una release: una linea para el aviso y el push.
String summarizeReleaseNotes(String notes) {
  final flat = notes.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (flat.isEmpty) return 'Hay una version nueva disponible.';
  if (flat.length <= 140) return flat;
  return '${flat.substring(0, 137)}...';
}

/// Resultado de buscar actualizaciones.
class UpdateCheck {
  const UpdateCheck({
    required this.currentVersion,
    this.latest,
    this.source = UpdateSource.none,
    this.error,
  });

  /// Version instalada en el dispositivo.
  final String currentVersion;

  /// Ultima release conocida, o null si no respondio ninguna fuente.
  final AppRelease? latest;

  /// De donde salio [latest].
  final UpdateSource source;

  /// Mensaje legible cuando la consulta fallo.
  final String? error;

  /// Hay una version mas nueva que la instalada?
  bool get isUpdateAvailable =>
      latest != null &&
      UpdateService.isNewerVersion(latest!.version, currentVersion);

  /// La release sigue pendiente porque la persona no la ha descartado.
  bool get shouldPrompt =>
      isUpdateAvailable && !UpdateService.isDismissed(latest!.version);

  /// El aviso del sistema aun no se mostro para esta version.
  bool get shouldNotify =>
      isUpdateAvailable && !UpdateService.wasNotified(latest!.version);

  /// Copia con otro origen, util para las pruebas.
  UpdateCheck copySource(UpdateSource value) => UpdateCheck(
    currentVersion: currentVersion,
    latest: latest,
    source: value,
    error: error,
  );

  /// Etiqueta del origen, para mostrarla en Ajustes.
  String get sourceLabel => switch (source) {
    UpdateSource.github => 'GitHub Releases',
    UpdateSource.firestore => 'Firestore',
    UpdateSource.none => 'sin fuente',
  };
}

/// Busca actualizaciones publicadas y recuerda las ya anunciadas
/// (descartadas por la persona o ya notificadas por el sistema).
///
/// Reglas:
/// - Nunca lanza: un fallo de red o de permisos se traduce en un
///   [UpdateCheck] con [UpdateSource.none] y un mensaje en `error`.
/// - Fuentes: GitHub Releases si hay repo configurado y, como respaldo,
///   el documento de Firestore `app_updates/latest`.
/// - Las comparaciones de version son funciones estaticas puras para que las
///   pruebas puedan ejercitarlas sin red ni plugins de plataforma.
class UpdateService {
  UpdateService._();

  /// Tiempo maximo de espera de cada fuente remota.
  static const Duration _timeout = Duration(seconds: 8);

  static String? _currentVersion;
  static String _dismissed = '';
  static String _notified = '';

  // ── Estado local persistido ───────────────────────────────────────────

  /// Version que la persona descarto con "Ahora no".
  static String get dismissedVersion => _dismissed;

  /// Version para la que ya se mostro la notificacion del sistema.
  static String get notifiedVersion => _notified;

  /// Carga las marcas desde SharedPreferences.
  ///
  /// La app la dispara en segundo plano al arrancar, asi que [ensureLoaded]
  /// (llamado por [check]) espera a esa misma promesa: de lo contrario el
  /// chequeo podria leeria marcas vacias y volver a sugerir una version que
  /// la persona ya habia descartado.
  static Future<void> ensureLoaded() => _loading ??= _loadState();

  static Future<void>? _loading;

  static Future<void> _loadState() async {
    _dismissed =
        await SessionStore.loadString(AppConfig.keyUpdateDismissedVersion) ??
        '';
    _notified =
        await SessionStore.loadString(AppConfig.keyUpdateNotifiedVersion) ?? '';
  }

  /// Marca [version] como descartada: no se volvera a sugerir hasta que
  /// exista una version mas nueva.
  static Future<void> dismiss(String version) async {
    _dismissed = version;
    await SessionStore.saveString(AppConfig.keyUpdateDismissedVersion, version);
  }

  /// Marca [version] como ya notificada por el sistema.
  static Future<void> markNotified(String version) async {
    _notified = version;
    await SessionStore.saveString(AppConfig.keyUpdateNotifiedVersion, version);
  }

  static bool isDismissed(String version) => version == _dismissed;

  static bool wasNotified(String version) => version == _notified;

  // ── Comparacion de versiones ──────────────────────────────────────────

  /// Normaliza etiqueta o version a semver de tres partes.
  ///
  /// La convencion del proyecto es `vN` en la etiqueta y `0.0.N` en
  /// pubspec.yaml (v8 -> 0.0.8, v9 -> 0.0.9, v10 -> 0.0.10), asi que las
  /// partes que falten se rellenan por la IZQUIERDA con ceros:
  ///
  /// | Entrada      | Resultado  |
  /// |--------------|------------|
  /// | `v10`        | `0.0.10`   |
  /// | `v9.1`       | `0.9.1`    |
  /// | `v0.0.11`    | `0.0.11`   |
  /// | `0.0.11+12`  | `0.0.11`   |
  /// | `V1.2.3-rc1` | `1.2.3`    |
  ///
  /// Rellenar por la izquierda (y no por la derecha como `10` -> `10.0.0`)
  /// es lo que hace que un tag `v10` signifique exactamente la misma version
  /// que el `0.0.10` de pubspec.yaml. Con el otro relleno, `10.0.0` se
  /// compararia como mas nueva que `0.0.10` y la app avisaria de una
  /// actualizacion inexistente a quien ya esta al dia.
  static String normalizeVersion(String raw) {
    var value = raw.trim().toLowerCase();
    if (value.startsWith('v')) value = value.substring(1).trim();
    // Fuera el numero de build de pubspec (+12) y el sufijo -rc1.
    value = value.split('+').first.split('-').first.trim();
    if (value.isEmpty) return '0.0.0';

    final numbers = <int>[];
    for (final part in value.split('.')) {
      if (part.isEmpty) break;
      final parsed = int.tryParse(part);
      if (parsed == null) break;
      numbers.add(parsed);
    }
    if (numbers.isEmpty) return '0.0.0';
    while (numbers.length < 3) {
      numbers.insert(0, 0);
    }
    return '${numbers[0]}.${numbers[1]}.${numbers[2]}';
  }

  /// Compara dos versiones. Devuelve > 0 si [candidate] es mas nueva.
  static int compareVersions(String candidate, String current) {
    final a = normalizeVersion(candidate).split('.').map(int.parse).toList();
    final b = normalizeVersion(current).split('.').map(int.parse).toList();
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return 0;
  }

  /// Es [candidate] estrictamente mas nueva que [current]?
  static bool isNewerVersion(String candidate, String current) =>
      compareVersions(candidate, current) > 0;

  /// Version instalada en el dispositivo (de pubspec.yaml).
  static Future<String> currentVersion() async {
    final cached = _currentVersion;
    if (cached != null) return cached;
    try {
      final info = await PackageInfo.fromPlatform();
      final value = normalizeVersion(info.version);
      _currentVersion = value;
      return value;
    } catch (error) {
      debugPrint('No se pudo leer la version del paquete: $error');
      return '0.0.0';
    }
  }

  // ── Consulta de las fuentes ───────────────────────────────────────────

  /// Ultima release publicada, sin comparar con la version instalada.
  /// Devuelve null si ninguna fuente respondio.
  static Future<AppRelease?> fetchLatest() async {
    if (AppConfig.githubConfigured) {
      final release = await _fetchFromGithub();
      if (release != null) return release;
    }
    return _fetchFromFirestore();
  }

  static Future<AppRelease?> _fetchFromGithub() async {
    try {
      final response = await http
          .get(
            Uri.parse(AppConfig.githubLatestReleaseUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': '2022-11-28',
              'User-Agent': 'Vitals-Android',
            },
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        debugPrint('GitHub releases respondio ${response.statusCode}');
        return null;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final release = AppRelease.fromGithub(decoded);
      if (release.version == '0.0.0') return null;
      return release;
    } catch (error) {
      debugPrint('GitHub releases no disponible: $error');
      return null;
    }
  }

  static Future<AppRelease?> _fetchFromFirestore() async {
    await FirebaseService.ensureInitialized();
    if (!FirebaseService.isReady) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection(AppConfig.updatesCollection)
          .doc(AppConfig.updatesDocId)
          .get();
      final data = doc.data();
      if (data == null) return null;
      final release = AppRelease.fromFirestore(data);
      if (release.version == '0.0.0') return null;
      return release;
    } catch (error) {
      debugPrint('Firestore updates no disponible: $error');
      return null;
    }
  }

  // ── Chequeo completo ──────────────────────────────────────────────────

  /// Toca volver a comprobar por red?
  ///
  /// [force] lo usa el boton "Buscar actualizaciones" de Ajustes, que
  /// siempre quiere una respuesta real.
  static Future<bool> shouldCheck({bool force = false}) async {
    if (force) return true;
    final last = await SessionStore.loadInt(AppConfig.keyUpdateLastCheckMillis);
    if (last == null) return true;
    final elapsed = DateTime.now().millisecondsSinceEpoch - last;
    return elapsed >= AppConfig.updateCheckIntervalHours * 3600 * 1000;
  }

  /// Busca actualizaciones y guarda la marca de tiempo del chequeo.
  static Future<UpdateCheck> check({bool force = false}) async {
    await ensureLoaded();
    final installed = await currentVersion();
    if (!await shouldCheck(force: force)) {
      return UpdateCheck(currentVersion: installed);
    }
    await SessionStore.saveInt(
      AppConfig.keyUpdateLastCheckMillis,
      DateTime.now().millisecondsSinceEpoch,
    );

    final release = await fetchLatest();
    if (release == null) {
      return UpdateCheck(
        currentVersion: installed,
        error: AppConfig.githubConfigured
            ? 'No se pudo consultar la ultima version publicada.'
            : 'Todavia no hay una fuente de versiones configurada.',
      );
    }
    return UpdateCheck(
      currentVersion: installed,
      latest: release,
      source: AppConfig.githubConfigured
          ? UpdateSource.github
          : UpdateSource.firestore,
    );
  }

  /// Novedades resumidas de la release.
  static String summary(AppRelease release) =>
      summarizeReleaseNotes(release.notes);

  /// Abre el enlace de descarga de la release en el navegador.
  static Future<bool> openRelease(AppRelease release) {
    final target = release.url;
    if (target == null || target.isEmpty) return Future.value(false);
    final uri = Uri.tryParse(target);
    if (uri == null || !uri.hasScheme) return Future.value(false);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
