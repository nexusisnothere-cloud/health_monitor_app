/// Métricas de un día. Para una cuenta nueva todos los valores son cero:
/// la app nunca inventa datos de ejemplo.
class DailyMetrics {
  final DateTime date;
  final int steps;
  final double calories;
  final double distanceKm;
  final double waterLiters;
  final int activeMinutes;

  const DailyMetrics({
    required this.date,
    this.steps = 0,
    this.calories = 0,
    this.distanceKm = 0,
    this.waterLiters = 0,
    this.activeMinutes = 0,
  });

  factory DailyMetrics.empty(DateTime day) => DailyMetrics(date: dayOnly(day));

  static DateTime dayOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Clave estable por día, usada como id de documento.
  String get id =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  DailyMetrics copyWith({
    DateTime? date,
    int? steps,
    double? calories,
    double? distanceKm,
    double? waterLiters,
    int? activeMinutes,
  }) {
    return DailyMetrics(
      date: date ?? this.date,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      distanceKm: distanceKm ?? this.distanceKm,
      waterLiters: waterLiters ?? this.waterLiters,
      activeMinutes: activeMinutes ?? this.activeMinutes,
    );
  }

  Map<String, dynamic> toMap() => {
    'date': date.toIso8601String(),
    'steps': steps,
    'calories': calories,
    'distanceKm': distanceKm,
    'waterLiters': waterLiters,
    'activeMinutes': activeMinutes,
  };

  factory DailyMetrics.fromMap(Map<String, dynamic> map) {
    final raw = map['date'];
    DateTime parsed;
    if (raw is String) {
      parsed = DateTime.tryParse(raw) ?? DateTime.now();
    } else if (raw is DateTime) {
      parsed = raw;
    } else {
      parsed = DateTime.now();
    }
    return DailyMetrics(
      date: dayOnly(parsed),
      steps: (map['steps'] as num?)?.toInt() ?? 0,
      calories: (map['calories'] as num?)?.toDouble() ?? 0,
      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 0,
      waterLiters: (map['waterLiters'] as num?)?.toDouble() ?? 0,
      activeMinutes: (map['activeMinutes'] as num?)?.toInt() ?? 0,
    );
  }

  /// Metros recorridos estimados con la zancada según estatura.
  static double distanceFor({required int steps, required double heightCm}) {
    if (heightCm <= 0) return 0;
    final strideMeters = (heightCm * 0.414) / 100;
    return steps * strideMeters / 1000;
  }

  /// Calorías estimadas con MET según edad y peso.
  static double caloriesFor({
    required int steps,
    required double weightKg,
    required double heightCm,
    required int age,
  }) {
    if (steps <= 0 || weightKg <= 0 || heightCm <= 0) return 0;
    final km = distanceFor(steps: steps, heightCm: heightCm);
    final hours = km / 4.5;
    final met = age >= 65
        ? 2.8
        : age < 18
        ? 3.2
        : 3.5;
    return met * weightKg * hours;
  }
}
