class HealthInsight {
  final String title;
  final String summary;
  final List<String> recommendations;
  final List<String> routines;

  const HealthInsight({
    required this.title,
    required this.summary,
    required this.recommendations,
    required this.routines,
  });
}

class HealthInsights {
  HealthInsights._();

  static const general = HealthInsight(
    title: 'Bienestar general',
    summary: 'Mantén hábitos regulares y registra cómo te sientes cada día.',
    recommendations: [
      'Prioriza alimentos variados y poco procesados.',
      'Bebe agua de forma regular durante el día.',
      'Consulta a un profesional antes de cambiar tu tratamiento.',
    ],
    routines: [
      'Camina 20 a 30 minutos a un ritmo cómodo.',
      'Duerme con horarios constantes.',
      'Haz una pausa activa cada hora.',
    ],
  );

  static const diabetes1 = HealthInsight(
    title: 'Diabetes tipo 1',
    summary:
        'El seguimiento de glucosa y el tratamiento indicado son prioritarios.',
    recommendations: [
      'Sigue el plan de insulina indicado por tu equipo médico.',
      'Registra glucosa, comidas y síntomas para detectar patrones.',
      'Lleva una fuente de carbohidratos de acción rápida.',
    ],
    routines: [
      'Revisa tu glucosa según tu plan personal.',
      'Combina actividad suave con una correcta planificación de comidas.',
      'Revisa tus pies diariamente.',
    ],
  );

  static const diabetes2 = HealthInsight(
    title: 'Diabetes tipo 2',
    summary: 'Los hábitos sostenibles pueden ayudarte a controlar tu salud metabólica.',
    recommendations: [
      'Prefiere fibra, verduras, legumbres y proteínas magras.',
      'Distribuye tus comidas según la indicación profesional.',
      'No suspendas medicamentos sin consultar a tu médico.',
    ],
    routines: [
      'Camina 10 minutos después de una comida si es seguro para ti.',
      'Registra pasos y energía para ajustar tu ritmo.',
      'Mantén una rutina de sueño estable.',
    ],
  );

  static const hypertension = HealthInsight(
    title: 'Hipertensión',
    summary: 'Registra tus mediciones y reduce factores que eleven tu presión.',
    recommendations: [
      'Modera la sal y revisa el sodio de los alimentos preparados.',
      'Toma tus medicamentos exactamente como fueron indicados.',
      'Registra presión, hora y contexto de cada medición.',
    ],
    routines: [
      'Haz actividad aeróbica moderada de forma progresiva.',
      'Practica respiración lenta durante unos minutos.',
      'Prioriza descanso y pausas de recuperación.',
    ],
  );

  static const cholesterol = HealthInsight(
    title: 'Colesterol alto',
    summary: 'La alimentación y el movimiento constante apoyan el plan médico.',
    recommendations: [
      'Aumenta fibra soluble con avena, legumbres y frutas.',
      'Prefiere grasas insaturadas y limita grasas trans.',
      'Revisa tus análisis con tu profesional de salud.',
    ],
    routines: [
      'Acumula movimiento moderado durante la semana.',
      'Planifica comidas antes de comprar.',
      'Registra peso y energía sin perseguir cambios extremos.',
    ],
  );

  static HealthInsight forCondition(String condition) {
    switch (condition) {
      case 'Diabetes tipo 1':
        return diabetes1;
      case 'Diabetes tipo 2':
        return diabetes2;
      case 'Hipertensión':
        return hypertension;
      case 'Colesterol alto':
        return cholesterol;
      default:
        return general;
    }
  }
}
