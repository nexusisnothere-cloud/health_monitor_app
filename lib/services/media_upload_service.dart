import 'dart:io';

/// Microservicio preparado para subidas de multimedia no de perfil.
///
/// Hoy se construye sobre [File] local y sobre el espacio de Storage para
/// usuarios. En esta version concreta el selector nativo usado por la app es
/// `image_picker`; cuando la app necesite audio o video, este es el punto para
/// conectar `media_picker` o `file_picker` y rehusar la misma logica de
/// copia segura y mime real.
class MediaUploadService {
  MediaUploadService._();

  static const String profilePath = 'users/{userId}/profile/profile.jpg';
  static const String mediaPath = 'users/{userId}/media';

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
    return 'users/$userId/media/$sanitized';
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
}

enum MediaKind { image, video, audio, document, unknown }