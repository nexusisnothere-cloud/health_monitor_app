/// Utilidades de conversión de unidades para los formularios.
///
/// El idioma español usa coma decimal y mucha gente escribe su estatura como
/// metros ("1.70"), no en centímetros ("170"). Estas funciones aceptan ambas
/// formas para que la app nunca confunda 1.70 m con 1.70 cm.
library;

/// Convierte el texto de un campo de estatura a centímetros.
///
/// * `'170'` o `'170.5'` → se interpretan como centímetros.
/// * `'1.70'`, `'1,70'` o `'1.7'` → se interpretan como metros (170 cm).
///
/// Devuelve `null` cuando el texto no es un número o cae fuera del rango
/// humano razonable (50 a 250 cm).
double? parseHeightCm(String? raw) {
  if (raw == null) return null;
  final cleaned = raw.trim().replaceAll(',', '.');
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || value <= 0) return null;

  // Un valor menor o igual a 3 solo puede estar expresado en metros.
  final cm = value <= 3 ? value * 100 : value;
  if (cm < 50 || cm > 250) return null;
  return cm;
}

/// Convierte el texto de un campo de peso a kilogramos.
///
/// Acepta coma o punto decimal y descarta valores fuera de 1 a 500 kg.
double? parseWeightKg(String? raw) {
  if (raw == null) return null;
  final cleaned = raw.trim().replaceAll(',', '.');
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
    if (value == null || value <= 0 || value > 500) return null;
  return value;
}

/// Convierte el texto de una meta de pasos a entero.
///
/// Acepta notación española (`'8.000'`, `'8,000'`) y número plano (`'8000'`):
///
/// ```dart
/// parseGoalSteps('8.000');  // → 8000
/// parseGoalSteps('8,000');  // → 8000
/// parseGoalSteps('8000');  // → 8000
/// parseGoalSteps('abc');   // → null
/// parseGoalSteps('-10');   // → null (debe ser positivo)
/// ```
int? parseGoalSteps(String? raw) {
  if (raw == null) return null;
  final cleaned = raw.trim().replaceAll('.', '').replaceAll(',', '');
  final value = int.tryParse(cleaned);
  if (value == null || value <= 0) return null;
  return value;
}
