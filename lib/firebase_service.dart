import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'dataconnect_generated/generated.dart';
import 'firebase_options.dart';

class FirebaseService {
  FirebaseService._();

  static Future<void>? _initialization;

  static bool get isReady => Firebase.apps.isNotEmpty;

  static User? get currentUser =>
      isReady ? FirebaseAuth.instance.currentUser : null;

  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } on FirebaseException catch (error) {
      // Firebase options are supplied by FlutterFire for each target platform.
      // Keep the UI available until those platform files are configured.
      debugPrint('Firebase no inicializado: ${error.code}');
    } catch (error) {
      debugPrint('Firebase no inicializado: $error');
    }
  }

  static Future<void> ensureInitialized() {
    return _initialization ??= initialize();
  }

  static Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    await ensureInitialized();
    if (!isReady) {
      throw StateError('Firebase aún no está configurado en este dispositivo.');
    }
    return FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  static Future<UserCredential> createAccount({
    required String email,
    required String password,
  }) async {
    await ensureInitialized();
    if (!isReady) {
      throw StateError('Firebase aún no está configurado en este dispositivo.');
    }
    return FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  static Future<UserCredential?> signInWithGoogle() async {
    await ensureInitialized();
    if (!isReady) {
      throw StateError('Firebase aún no está configurado en este dispositivo.');
    }

    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return null;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    return FirebaseAuth.instance.signInWithCredential(credential);
  }

  /// Traduce el fallo de Google a un mensaje que diga que hacer.
  ///
  /// El codigo 10 (DEVELOPER_ERROR) aparece cuando el paquete o la huella
  /// con la que se firma el APK no estan dados de alta en Firebase Console.
  /// Antes se mostraba "revisa tu conexion", que es falso: no es un problema
  /// de red y reintentar no lo arregla.
  static String describeGoogleSignInError(Object error) {
    final text = error.toString();

    // El orden importa: la cancelacion (125) tambien llega envuelta en
    // sign_in_failed, asi que se descarta antes de interpretar el codigo 10.
    if (text.contains('125') || text.contains('canceled')) {
      return 'Se cancelo el acceso con Google.';
    }
    if (text.contains('DEVELOPER_ERROR') || text.contains('i8: 10:')) {
      return 'Esta version de la app no esta registrada en Firebase. '
          'Hay que anadir su huella SHA-1 en Firebase Console '
          '(Project settings > Your apps > Android app > '
          'SHA certificate fingerprints).';
    }
    if (text.contains('network') || text.contains('SocketException')) {
      return 'No hay conexion con Google. Revisa tu internet e intentalo '
          'de nuevo.';
    }
    return 'No se pudo completar el acceso con Google. Intentalo de nuevo.';
  }

  static const String adminEmail = 'vcponcezapata@gmail.com';

  static bool isEmailAdmin(String? email) {
    if (email == null) return false;
    return email.trim().toLowerCase() == adminEmail.toLowerCase();
  }

  static bool get isCurrentUserAdmin => isEmailAdmin(currentUser?.email);

  static Future<void> saveProfile(Map<String, dynamic> profile) async {
    await ensureInitialized();
    if (!isReady) {
      throw StateError('Firebase aún no está configurado en este dispositivo.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('No hay una sesión de Firebase activa.');
    }

    final email = (profile['email'] as String?) ?? user.email ?? '';
    final isAdmin = isEmailAdmin(email);
    final mutableProfile = Map<String, dynamic>.from(profile);
    mutableProfile['email'] = email;
    mutableProfile['role'] = isAdmin ? 'admin' : 'usuario';
    mutableProfile['isAdmin'] = isAdmin;
    mutableProfile['updatedAt'] = FieldValue.serverTimestamp();

    final profileRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);
    await profileRef.set(mutableProfile, SetOptions(merge: true));

    // Firestore conserva el perfil para la interfaz en tiempo real. Data
    // Connect replica el perfil completo en PostgreSQL para consultas y
    // análisis relacionales, sin impedir el uso de la app si está sin red.
    final savedProfile = await profileRef.get();
    await _syncProfileToDataConnect(savedProfile.data() ?? mutableProfile);
  }

  static Future<void> _syncProfileToDataConnect(
    Map<String, dynamic> profile,
  ) async {
    String? text(String key) => profile[key] as String?;
    int? integer(String key) => (profile[key] as num?)?.toInt();
    double? decimal(String key) => (profile[key] as num?)?.toDouble();
    bool? flag(String key) => profile[key] as bool?;

    final name = text('nombre')?.trim();
    try {
      await ExampleConnector.instance
          .upsertMyHealthProfile(
            name: name == null || name.isEmpty ? 'Usuario' : name,
          )
          .lastName(text('apellidoPaterno'))
          .maternalLastName(text('apellidoMaterno'))
          .email(text('email'))
          .age(integer('edad'))
          .gender(text('genero'))
          .condition(text('condicionCronica'))
          .allergies(text('alergias'))
          .chronicDiseases(text('enfermedadesCronicas'))
          .weightKg(decimal('peso'))
          .heightCm(decimal('estatura'))
          .profilePhotoUrl(text('fotoPerfil'))
          .accelerometerAvailable(flag('accelPermission'))
          .activityRecognitionGranted(flag('pedometerPermission'))
          .dailyGoal(integer('dailyGoal'))
          .weeklyGoal(integer('weeklyGoal'))
          .monthlyGoal(integer('monthlyGoal'))
          .execute();
    } catch (error) {
      // La copia principal queda en Firestore. Se reintentará en la siguiente
      // actualización de perfil cuando Data Connect vuelva a estar disponible.
      debugPrint('Perfil no sincronizado con Data Connect: $error');
    }
  }

  /// Sube la foto al espacio privado del usuario y devuelve una URL persistente.
  /// Nunca se guarda una ruta local del dispositivo en Firestore.
  static Future<String> uploadProfilePhoto(File image) async {
    await ensureInitialized();
    if (!isReady) {
      throw StateError('Firebase aún no está configurado en este dispositivo.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Inicia sesión para guardar tu foto de perfil.');
    }
    if (!await image.exists()) {
      throw StateError('No se pudo acceder a la foto seleccionada.');
    }

    final reference = FirebaseStorage.instance.ref().child(
      'users/${user.uid}/profile/profile.jpg',
    );
    await reference.putFile(
      image,
      SettableMetadata(contentType: 'image/jpeg', cacheControl: 'no-cache'),
    );
    return reference.getDownloadURL();
  }

  static Future<Map<String, dynamic>?> fetchProfile([String? uid]) async {
    await ensureInitialized();
    final targetUid = uid ?? currentUser?.uid;
    if (targetUid == null || !isReady) return null;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(targetUid)
          .get();
      return doc.data();
    } catch (e) {
      debugPrint('Error al obtener perfil: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> fetchAllUsersForAdmin() async {
    await ensureInitialized();
    if (!isReady || !isCurrentUserAdmin) return [];

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .limit(50)
          .get();
      return snapshot.docs
          .map((doc) => {'uid': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      debugPrint('Error al listar usuarios para admin: $e');
      return [];
    }
  }

  static Future<void> signOut() => FirebaseAuth.instance.signOut();
}
