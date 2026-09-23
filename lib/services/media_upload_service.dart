import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../firebase_service.dart';

/// Archivo multimedia del usuario ya guardado en la nube.
class MediaAttachment {
  const MediaAttachment({
    required this.url,
    required this.name,
    required this.kind,
    this.bytes = 0,
    this.createdAt,
  });

  final String url;
  final String name;
  final MediaKind kind;
  final int bytes;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
    'url': url,
    'name': name,
    'kind': kind.name,
    'bytes': bytes,
    'createdAt': FieldValue.serverTimestamp(),
  };

  factory MediaAttachment.fromMap(Map<String, dynamic> map) {
    final name = (map['name'] as String?) ?? 'Archivo';
    return MediaAttachment(
      url: (map['url'] as String?) ?? '',
      name: name,
      kind: MediaKind.values.firstWhere(
        (k) => k.name == map['kind'],
        orElse: () => MediaUploadService.kindOf(name),
      ),
      bytes: (map['bytes'] as num?)?.toInt() ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Subida de multimedia del usuario (imagenes, video y audio) al espacio
/// privado de Storage `users/{uid}/media` y su registro en Firestore.
///
/// El selector nativo que usa la app hoy es `image_picker` (fotos y video).
/// Para audio o documentos basta con llamar a [upload] con el archivo elegido
/// por `file_picker`; la validacion de tipo y la subida son las mismas.
class MediaUploadService {
  MediaUploadService._();

  static const String profilePath = 'users/{userId}/profile/profile.jpg';
  static const String mediaPath = 'users/{userId}/media';

  /// Limite alineado con las reglas de Storage.
  static const int maxBytes = 50 * 1024 * 1024;

  /// Genera una referencia de Storage para multimedia del usuario.
  ///
  /// Esta ruta es independiente del archivo fijo de foto de perfil y puede
  /// almacenar multiples archivos (audio, video, imagenes) sin pollutla.
  static String mediaRef({
    required String userId,
    required String fileName,
  }) {
    // Los nombres con extension conservan el contexto original del medio.
    final sanitized = fileName.replaceAll(RegExp(r'[^\w\.\-]'), '_');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return 'users/$userId/media/${stamp}_$sanitized';
  }

  /// Devuelve la extension normalizada de un archivo, o valores vacios.
  static String extensionOf(String path) {
    final name = path.split('/').where((p) => p.isNotEmpty).last;
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return '';
    return name.substring(dot).toLowerCase();
  }

  /// Intenta inferir el tipo de medio desde extension y nombre.
  static MediaKind kindOf(String path) {
    final ext = extensionOf(path);
    if (ext == '') return MediaKind.unknown;
    if (['.jpg', '.jpeg', '.png', '.webp', '.gif', '.bmp'].contains(ext)) {
      return MediaKind.image;
    }
    if (['.mp4', '.mov', '.avi', '.mkv', '.webm'].contains(ext)) {
      return MediaKind.video;
    }
    if (['.mp3', '.wav', '.aac', '.ogg', '.flac', '.m4a'].contains(ext)) {
      return MediaKind.audio;
    }
    return MediaKind.document;
  }

  /// MIME real que se declara a Storage.
  ///
  /// Las reglas solo aceptan `image/*, video/*, audio/*` y `application/*`,
  /// asi que un tipo desconocido se envia como `application/octet-stream` en
  /// lugar de fallar la subida.
  static String contentTypeFor(MediaKind kind, String fileName) {
    final ext = extensionOf(fileName);
    switch (kind) {
      case MediaKind.image:
        if (ext == '.png') return 'image/png';
        if (ext == '.webp') return 'image/webp';
        if (ext == '.gif') return 'image/gif';
        return 'image/jpeg';
      case MediaKind.video:
        if (ext == '.webm') return 'video/webm';
        if (ext == '.mov') return 'video/quicktime';
        if (ext == '.mkv') return 'video/x-matroska';
        return 'video/mp4';
      case MediaKind.audio:
        if (ext == '.wav') return 'audio/wav';
        if (ext == '.ogg') return 'audio/ogg';
        if (ext == '.aac') return 'audio/aac';
        if (ext == '.flac') return 'audio/flac';
        if (ext == '.m4a') return 'audio/mp4';
        return 'audio/mpeg';
      case MediaKind.document:
      case MediaKind.unknown:
        return 'application/octet-stream';
    }
  }
  /// Sube un archivo al espacio del usuario y registra sus datos.
  static Future<MediaAttachment> upload({
    required File file,
    required String userId,
  }) async {
    if (!FirebaseService.isReady) {
      throw StateError('Firebase aún no está configurado en este dispositivo.');
    }
    if (userId.isEmpty) {
      throw StateError('Inicia sesión para guardar archivos.');
    }
    if (!await file.exists()) {
      throw StateError('No se pudo acceder al archivo seleccionado.');
    }
    final bytes = await file.length();
    if (bytes > maxBytes) {
      throw StateError('El archivo supera los 50 MB permitidos.');
    }

    final name = file.path.split('/').last;
    final kind = kindOf(name);
    final reference = FirebaseStorage.instance.ref().child(
      mediaRef(userId: userId, fileName: name),
    );
    await reference.putFile(
      file,
      SettableMetadata(contentType: contentTypeFor(kind, name)),
    );
    final url = await reference.getDownloadURL();

    final attachment = MediaAttachment(
      url: url,
      name: name,
      kind: kind,
      bytes: bytes,
    );
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('media')
          .add(attachment.toMap());
    } catch (_) {
      // El archivo ya está en Storage: si falla el índice se sigue mostrando
      // en la sesión actual sin romper la subida.
    }
    return attachment;
  }

  /// Lista los archivos ya subidos por el usuario, del más reciente al más
  /// antiguo. Devuelve vacío si no hay nube disponible.
  static Future<List<MediaAttachment>> list(String userId) async {
    if (!FirebaseService.isReady || userId.isEmpty) return const [];
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('media')
          .orderBy('createdAt', descending: true)
          .limit(30)
          .get();
      return snapshot.docs
          .map((doc) => MediaAttachment.fromMap(doc.data()))
          .where((item) => item.url.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

enum MediaKind { image, video, audio, document, unknown }