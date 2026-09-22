/// Niveles de rendimiento del sueño según las horas dormidas.
///
/// Se usa tanto en el registro manual de sueño ([SleepSymptoms]) como en la
/// lectura automática de Google Fit / Apple Health ([GoogleFitService]).
enum SleepPerformance {
  excellent('Excelente', 'Rango ideal: descanso reparador.'),
  good('Bueno', 'Cerca del ideal: descanso suficiente.'),
  fair('Regular', 'Descanso parcial: hay deuda de sueño leve.'),
  poor('Bajo', 'Descanso insuficiente: afecta tu salud diaria.');

  const SleepPerformance(this.label, this.description);

  /// Texto corto para mostrar en la interfaz.
  final String label;

  /// Explicación breve del nivel.
  final String description;

  /// `true` cuando el descanso es saludable (excelente o bueno).
  bool get isHealthy =>
      this == SleepPerformance.excellent || this == SleepPerformance.good;
}

/// Calcula el rendimiento del sueño a partir de las horas dormidas.
///
/// * 7 a 9 horas → [SleepPerformance.excellent]
/// * 6 a 10 horas → [SleepPerformance.good]
/// * 5 a 6 horas (o 10 a 11 horas) → [SleepPerformance.fair]
/// * menos de 5 horas (o más de 11) → [SleepPerformance.poor]
SleepPerformance evaluateSleepPerformance(double totalSleepHours) {
  if (totalSleepHours >= 7 && totalSleepHours <= 9) {
    return SleepPerformance.excellent;
  }
  if (totalSleepHours >= 6 && totalSleepHours <= 10) {
    return SleepPerformance.good;
  }
  if (totalSleepHours >= 5 && totalSleepHours <= 11) {
    return SleepPerformance.fair;
  }
  return SleepPerformance.poor;
}
