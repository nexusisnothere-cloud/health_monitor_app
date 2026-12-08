import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';
import '../core/app_config.dart';

/// Perfil de la persona usuaria. Es la fuente de verdad para decidir qué
/// interfaz se desbloquea: género (masculino/femenino) y regla de adulto
/// mayor (50 años o más, sin importar el género).
class UserProfile {
  final String uid;
  final String nombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final int edad;
  final double peso;
  final double estatura;
  final String alergias;
  final String enfermedadesCronicas;
  final bool accelPermission;
  final bool pedometerPermission;
  final String condicionCronica;
  final String email;
  final String genero;
  final String fotoPerfilUrl;
  final int dailyGoal;
  final int weeklyGoal;
  final int monthlyGoal;
  final double waterGoalLiters;
  final int sleepGoalMinutes;

  const UserProfile({
    this.uid = '',
    required this.nombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    required this.edad,
    required this.peso,
    required this.estatura,
    required this.alergias,
    required this.enfermedadesCronicas,
    required this.accelPermission,
    required this.pedometerPermission,
    required this.condicionCronica,
    this.email = '',
    this.genero = 'Hombre',
    this.fotoPerfilUrl = '',
    this.dailyGoal = AppConfig.defaultDailyGoal,
    this.weeklyGoal = AppConfig.defaultWeeklyGoal,
    this.monthlyGoal = AppConfig.defaultMonthlyGoal,
    this.waterGoalLiters = AppConfig.defaultWaterGoalLiters,
    this.sleepGoalMinutes = AppConfig.defaultSleepGoalMinutes,
  });

  /// Perfil vacío para una cuenta nueva: contadores y metas en cero.
  static const UserProfile empty = UserProfile(
    nombre: '',
    apellidoPaterno: '',
    apellidoMaterno: '',
    edad: 0,
    peso: 0,
    estatura: 0,
    alergias: '',
    enfermedadesCronicas: '',
    accelPermission: false,
    pedometerPermission: false,
    condicionCronica: 'Ninguna',
  );

  /// ¿Tiene la cuenta con rol de administrador?
  bool get isAdmin =>
      email.trim().toLowerCase() == AppConfig.adminEmail.toLowerCase();

  /// Interfaz femenina: calendario menstrual y recomendaciones del ciclo.
  bool get isFemale => genero.trim().toLowerCase().startsWith('m');

  /// Regla de 50+ aplicada sin importar el género.
  bool get isSenior => edad >= AppConfig.seniorAge;

  /// Acento visual del perfil.
  Color get accent =>
      AppColors.accentFor(isFemale: isFemale, isSenior: isSenior);

  String get displayName {
    final parts = [nombre, apellidoPaterno].where((p) => p.trim().isNotEmpty);
    final joined = parts.join(' ').trim();
    return joined.isEmpty ? 'Usuario' : joined;
  }

  String get genderLabel => isFemale ? 'Mujer' : 'Hombre';

  /// Índice de masa corporal (0 si aún no hay datos).
  double get imc {
    if (estatura <= 0 || peso <= 0) return 0;
    final m = estatura / 100;
    return peso / (m * m);
  }

  UserProfile copyWith({
    String? uid,
    String? nombre,
    String? apellidoPaterno,
    String? apellidoMaterno,
    int? edad,
    double? peso,
    double? estatura,
    String? alergias,
    String? enfermedadesCronicas,
    bool? accelPermission,
    bool? pedometerPermission,
    String? condicionCronica,
    String? email,
    String? genero,
    String? fotoPerfilUrl,
    int? dailyGoal,
    int? weeklyGoal,
    int? monthlyGoal,
    double? waterGoalLiters,
    int? sleepGoalMinutes,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      nombre: nombre ?? this.nombre,
      apellidoPaterno: apellidoPaterno ?? this.apellidoPaterno,
      apellidoMaterno: apellidoMaterno ?? this.apellidoMaterno,
      edad: edad ?? this.edad,
      peso: peso ?? this.peso,
      estatura: estatura ?? this.estatura,
      alergias: alergias ?? this.alergias,
      enfermedadesCronicas: enfermedadesCronicas ?? this.enfermedadesCronicas,
      accelPermission: accelPermission ?? this.accelPermission,
      pedometerPermission: pedometerPermission ?? this.pedometerPermission,
      condicionCronica: condicionCronica ?? this.condicionCronica,
      email: email ?? this.email,
      genero: genero ?? this.genero,
      fotoPerfilUrl: fotoPerfilUrl ?? this.fotoPerfilUrl,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      weeklyGoal: weeklyGoal ?? this.weeklyGoal,
      monthlyGoal: monthlyGoal ?? this.monthlyGoal,
      waterGoalLiters: waterGoalLiters ?? this.waterGoalLiters,
      sleepGoalMinutes: sleepGoalMinutes ?? this.sleepGoalMinutes,
    );
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'nombre': nombre,
    'apellidoPaterno': apellidoPaterno,
    'apellidoMaterno': apellidoMaterno,
    'edad': edad,
    'peso': peso,
    'estatura': estatura,
    'alergias': alergias,
    'enfermedadesCronicas': enfermedadesCronicas,
    'accelPermission': accelPermission,
    'pedometerPermission': pedometerPermission,
    'condicionCronica': condicionCronica,
    'email': email,
    'genero': genero,
    'fotoPerfil': fotoPerfilUrl,
    'dailyGoal': dailyGoal,
    'weeklyGoal': weeklyGoal,
    'monthlyGoal': monthlyGoal,
    'waterGoalLiters': waterGoalLiters,
    'sleepGoalMinutes': sleepGoalMinutes,
    'isAdmin': isAdmin,
    'role': isAdmin ? 'admin' : 'usuario',
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    int intOf(String key, int fallback) =>
        (map[key] as num?)?.toInt() ?? fallback;
    double doubleOf(String key, double fallback) =>
        (map[key] as num?)?.toDouble() ?? fallback;
    String stringOf(String key, [String fallback = '']) =>
        (map[key] as String?) ?? fallback;
    bool boolOf(String key) => (map[key] as bool?) ?? false;

    return UserProfile(
      uid: stringOf('uid'),
      nombre: stringOf('nombre', 'Usuario'),
      apellidoPaterno: stringOf('apellidoPaterno'),
      apellidoMaterno: stringOf('apellidoMaterno'),
      edad: intOf('edad', 0),
      peso: doubleOf('peso', 0),
      estatura: doubleOf('estatura', 0),
      alergias: stringOf('alergias'),
      enfermedadesCronicas: stringOf('enfermedadesCronicas'),
      accelPermission: boolOf('accelPermission'),
      pedometerPermission: boolOf('pedometerPermission'),
      condicionCronica: stringOf('condicionCronica', 'Ninguna'),
      email: stringOf('email'),
      genero: stringOf('genero', 'Hombre'),
      fotoPerfilUrl: stringOf('fotoPerfil'),
      dailyGoal: intOf('dailyGoal', AppConfig.defaultDailyGoal),
      weeklyGoal: intOf('weeklyGoal', AppConfig.defaultWeeklyGoal),
      monthlyGoal: intOf('monthlyGoal', AppConfig.defaultMonthlyGoal),
      waterGoalLiters: doubleOf(
        'waterGoalLiters',
        AppConfig.defaultWaterGoalLiters,
      ),
      sleepGoalMinutes: intOf(
        'sleepGoalMinutes',
        AppConfig.defaultSleepGoalMinutes,
      ),
    );
  }
}
