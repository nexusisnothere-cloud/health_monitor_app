import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_config.dart';
import '../firebase_service.dart';
import 'session_store.dart';

class AppRelease {
  const AppRelease({
    required this.version,
    this.tag,
    this.url,
    this.notes = '',
    this.publishedAt,
  });

  final String version;
  final String? tag;
  final String? url;
  final String notes;
  final DateTime? publishedAt;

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

enum UpdateSource { github, firestore, none }

String summarizeReleaseNotes(String notes) {
  final flat = notes.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (flat.isEmpty) return 'Hay una version nueva disponible.';
  if (flat.length <= 140) return flat;
  return '${flat.substring(0, 137)}...';
}

class UpdateCheck {
  const UpdateCheck({
    required this.currentVersion,
    this.latest,
    this.source = UpdateSource.none,
    this.error,
  });

  final String currentVersion;
  final AppRelease? latest;
  final UpdateSource source;
  final String? error;

  bool get isUpdateAvailable =>
      latest != null &&
      UpdateService.isNewerVersion(latest!.version, currentVersion);

  bool get shouldPrompt =>
      isUpdateAvailable && !UpdateService.isDismissed(latest!.version);

  bool get shouldNotify =>
      isUpdateAvailable && !UpdateService.wasNotified(latest!.version);

  UpdateCheck copySource(UpdateSource value) => UpdateCheck(
    currentVersion: currentVersion,
    latest: latest,
    source: value,
    error: error,
  );

  String get sourceLabel => switch (source) {
    UpdateSource.github => 'GitHub Releases',
    UpdateSource.firestore => 'Firestore',
    UpdateSource.none => 'sin fuente',
  };
}

class UpdateService {
  UpdateService._();

  static const Duration _timeout = Duration(seconds: 8);

  static String? _currentVersion;
  static String _dismissed = '';
  static String _notified = '';

  static String get dismissedVersion => _dismissed;
  static String get notifiedVersion => _notified;

  static Future<void> ensureLoaded() => _loading ??= _loadState();
  static Future<void>? _loading;

  static Future<void> _loadState() async {
    _dismissed =
        await SessionStore.loadString(AppConfig.keyUpdateDismissedVersion) ??
        '';
    _notified =
        await SessionStore.loadString(AppConfig.keyUpdateNotifiedVersion) ?? '';
  }

  static Future<void> dismiss(String version) async {
    _dismissed = version;
    await SessionStore.saveString(AppConfig.keyUpdateDismissedVersion, version);
  }

  static Future<void> markNotified(String version) async {
    _notified = version;
    await SessionStore.saveString(AppConfig.keyUpdateNotifiedVersion, version);
  }

  static bool isDismissed(String version) => version == _dismissed;
  static bool wasNotified(String version) => version == _notified;

  static String normalizeVersion(String raw) {
    var value = raw.trim().toLowerCase();
    if (value.startsWith('v')) value = value.substring(1).trim();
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

  static int compareVersions(String candidate, String current) {
    final a = normalizeVersion(candidate).split('.').map(int.parse).toList();
    final b = normalizeVersion(current).split('.').map(int.parse).toList();
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return 0;
  }

  static bool isNewerVersion(String candidate, String current) =>
      compareVersions(candidate, current) > 0;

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

  static Future<bool> shouldCheck({bool force = false}) async {
    if (force) return true;
    final last = await SessionStore.loadInt(AppConfig.keyUpdateLastCheckMillis);
    if (last == null) return true;
    final elapsed = DateTime.now().millisecondsSinceEpoch - last;
    return elapsed >= AppConfig.updateCheckIntervalHours * 3600 * 1000;
  }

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

  static String summary(AppRelease release) =>
      summarizeReleaseNotes(release.notes);

  static Future<bool> openRelease(AppRelease release) {
    final target = release.url;
    if (target == null || target.isEmpty) return Future.value(false);
    final uri = Uri.tryParse(target);
    if (uri == null || !uri.hasScheme) return Future.value(false);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}