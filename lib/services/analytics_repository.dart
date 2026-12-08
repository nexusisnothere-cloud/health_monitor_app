import 'package:cloud_firestore/cloud_firestore.dart';

/// Un evento de analítica leído de Firestore.
class AnalyticsEvent {
  final String id;
  final String name;
  final Map<String, dynamic> parameters;
  final DateTime? timestamp;
  final String? userId;

  const AnalyticsEvent({
    required this.id,
    required this.name,
    required this.parameters,
    this.timestamp,
    this.userId,
  });

  factory AnalyticsEvent.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final ts = data['timestamp'];
    return AnalyticsEvent(
      id: doc.id,
      name: (data['name'] as String?) ?? 'sin_nombre',
      parameters: Map<String, dynamic>.from(data['parameters'] ?? {}),
      timestamp: ts is Timestamp ? ts.toDate() : null,
      userId: (data['user_id'] as String?) ?? '',
    );
  }
}

/// Lee eventos de la colección `analytics_events` de Firestore.
class AnalyticsRepository {
  AnalyticsRepository._();
  static final AnalyticsRepository instance = AnalyticsRepository._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream de los últimos [limit] eventos, opcionalmente filtrados por usuario.
  Stream<List<AnalyticsEvent>> getEvents({
    String? userId,
    int limit = 100,
  }) {
    var query = _firestore
        .collection('analytics_events')
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (userId != null && userId.isNotEmpty) {
      query = query.where('user_id', isEqualTo: userId);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => AnalyticsEvent.fromDoc(doc))
          .toList();
    });
  }

  /// Cuenta cuántos eventos tiene un nombre concreto (ej. 'login').
  Future<int> countByName(String eventName, {String? userId}) async {
    var query = _firestore
        .collection('analytics_events')
        .where('name', isEqualTo: eventName);
    if (userId != null && userId.isNotEmpty) {
      query = query.where('user_id', isEqualTo: userId);
    }
    final snap = await query.get();
    return snap.size;
  }

  /// Suma un parámetro numérico de un evento (ej. sumar todos los 'steps').
  /// Devuelve la suma y la cantidad de eventos usados.
  Future<{int total, int count}> sumParameter(
    String eventName,
    String paramKey, {
    String? userId,
  }) async {
    var query = _firestore
        .collection('analytics_events')
        .where('name', isEqualTo: eventName);
    if (userId != null && userId.isNotEmpty) {
      query = query.where('user_id', isEqualTo: userId);
    }
    final snap = await query.get();
    int total = 0;
    int count = 0;
    for (final doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final params = Map<String, dynamic>.from(data['parameters'] ?? {});
      final val = params[paramKey];
      if (val is num) {
        total += val.toInt();
        count++;
      }
    }
    return {total: total, count: count};
  }
}