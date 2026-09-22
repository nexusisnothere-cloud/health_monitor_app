import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_data_connect/firebase_data_connect.dart' as dc;

import 'dataconnect_generated/generated.dart';
import 'firebase_service.dart';
import 'services/google_fit_service.dart';

class HealthSample {
  final DateTime date;
  final int steps;
  final double calories;
  final double waterLiters;
  final double distanceKm;

  const HealthSample({
    required this.date,
    required this.steps,
    required this.calories,
    this.waterLiters = 0,
    this.distanceKm = 0,
  });

  Map<String, dynamic> toMap() => {
    'date': Timestamp.fromDate(date),
    'steps': steps,
    'calories': calories,
    'waterLiters': waterLiters,
    'distanceKm': distanceKm,
  };

  HealthSample copyWith({
    DateTime? date,
    int? steps,
    double? calories,
    double? waterLiters,
    double? distanceKm,
  }) {
    return HealthSample(
      date: date ?? this.date,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      waterLiters: waterLiters ?? this.waterLiters,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }

  factory HealthSample.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date'];
    return HealthSample(
      date: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
      steps: (map['steps'] as num?)?.toInt() ?? 0,
      calories: (map['calories'] as num?)?.toDouble() ?? 0,
      waterLiters: (map['waterLiters'] as num?)?.toDouble() ?? 0,
      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 0,
    );
  }
}

class HealthDataService {
  HealthDataService._();

  static CollectionReference<Map<String, dynamic>> _samples(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('healthSamples');
  }

  static Stream<List<HealthSample>> watchSamples(String uid) {
    return _samples(uid)
        .orderBy('date', descending: true)
        .limit(30)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => HealthSample.fromMap(doc.data()))
              .toList(),
        );
  }

  static Future<void> addSample(HealthSample sample) async {
    final user = FirebaseService.currentUser;
    if (user == null) return;

    await _samples(user.uid).add(sample.toMap());
    await _addSampleToPostgres(sample);
  }

  /// Sincroniza datos de Google Fit / Apple Health con la base de datos local
  /// y Firebase. Devuelve un resumen del resultado para informar al usuario.
  static Future<GoogleFitSyncResult> syncFromGoogleFit() async {
    final user = FirebaseService.currentUser;
    if (user == null) {
      return const GoogleFitSyncResult(
        available: false,
        authorized: false,
        daysSynced: 0,
      );
    }

    final available = await GoogleFitService.instance.isAvailable();
    if (!available) {
      return const GoogleFitSyncResult(
        available: false,
        authorized: false,
        daysSynced: 0,
      );
    }

    final authorized = await GoogleFitService.instance.requestPermissions();
    if (!authorized) {
      return const GoogleFitSyncResult(
        available: true,
        authorized: false,
        daysSynced: 0,
      );
    }

    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final externalSamples = await GoogleFitService.instance.fetchHealthData(
      startDate: weekAgo,
      endDate: now,
    );

    // Combina: para cada día, suma los datos de Google Fit con los existentes.
    for (final external in externalSamples) {
      final querySnapshot = await _samples(user.uid)
          .where('date', isEqualTo: Timestamp.fromDate(external.date))
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        // No existe aún, inserta directamente.
        await _samples(user.uid).add(external.toMap());
      } else {
        final doc = querySnapshot.docs.first;
        final existing = HealthSample.fromMap(doc.data());

        // Fusiona sumando los valores de Google Fit.
        final merged = HealthSample(
          date: existing.date,
          steps: existing.steps + external.steps,
          calories: existing.calories + external.calories,
          waterLiters: existing.waterLiters + external.waterLiters,
          distanceKm: existing.distanceKm + external.distanceKm,
        );

        await doc.reference.update(merged.toMap());
      }
      await _addSampleToPostgres(external);
    }

    return GoogleFitSyncResult(
      available: true,
      authorized: true,
      daysSynced: externalSamples.length,
    );
  }

  /// Réplica cada muestra en Cloud SQL (Firebase Data Connect) para que las
  /// estadísticas históricas funcionen aunque Firestore esté offline.
  static Future<void> _addSampleToPostgres(HealthSample sample) async {
    try {
      await ExampleConnector.instance
          .addHealthSample(
            recordedAt: dc.Timestamp.fromJson(
              sample.date.toUtc().toIso8601String(),
            ),
            steps: sample.steps,
            calories: sample.calories,
            waterLiters: sample.waterLiters,
            distanceKm: sample.distanceKm,
          )
          .execute();
    } on Exception {
      // Firestore remains the live UI source while Data Connect is unavailable.
    }
  }
}

/// Resultado de la sincronización con Google Fit / Apple Health.
class GoogleFitSyncResult {
  const GoogleFitSyncResult({
    required this.available,
    required this.authorized,
    required this.daysSynced,
  });

  /// `true` cuando Health Connect / HealthKit existe en el dispositivo.
  final bool available;

  /// `true` cuando el usuario concedió los permisos de lectura.
  final bool authorized;

  /// Número de días con datos importados en la última sincronización.
  final int daysSynced;

  /// Mensaje listo para mostrar al usuario.
  String get message {
    if (!available) {
      return 'Health Connect no está instalado. Instálalo desde Play Store.';
    }
    if (!authorized) {
      return 'Permisos de salud denegados. Actívalos para importar tus datos.';
    }
    if (daysSynced == 0) {
      return 'Conexión activa, pero aún no hay datos de salud para importar.';
    }
    return 'Datos sincronizados: $daysSynced día(s) desde Google Fit.';
  }
}
