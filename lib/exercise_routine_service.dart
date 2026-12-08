import 'package:material_ui/material_ui.dart';

import 'dataconnect_generated/generated.dart';

/// Panel de un día de rutina de ejercicio personalizada.
class RoutinePanel {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<String> exercises;
  final String duration;

  const RoutinePanel({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.exercises,
    required this.duration,
  });
}

/// Resumen del análisis de actividad para personas mayores de 50 años,
/// calculado con las muestras guardadas en la base PostgreSQL
/// (Firebase Data Connect).
class SeniorActivityAnalysis {
  final bool available;
  final int daysAnalyzed;
  final double averageSteps;
  final double averageActiveMinutes;
  final double averageWaterLiters;
  final List<String> findings;

  const SeniorActivityAnalysis({
    required this.available,
    required this.daysAnalyzed,
    required this.averageSteps,
    required this.averageActiveMinutes,
    required this.averageWaterLiters,
    required this.findings,
  });

  factory SeniorActivityAnalysis.unavailable() => const SeniorActivityAnalysis(
    available: false,
    daysAnalyzed: 0,
    averageSteps: 0,
    averageActiveMinutes: 0,
    averageWaterLiters: 0,
    findings: [],
  );
}

/// Cuidados recomendados para adultos mayores (50+), sin importar el género.
class SeniorCareTip {
  final String title;
  final String description;
  final IconData icon;

  const SeniorCareTip({
    required this.title,
    required this.description,
    required this.icon,
  });
}

class ExerciseRoutineService {
  ExerciseRoutineService._();

  static const String medicalDisclaimer =
      'Estas rutinas son orientativas y de baja intensidad. No sustituyen la '
      'valoración de un médico o entrenador. Detén cualquier ejercicio que '
      'cause dolor, mareo o falta de aire y consulta a tu profesional.';

  /// Genera paneles de rutina a partir de EDAD, PADECIMIENTO CRÓNICO,
  /// ESTATURA y GÉNERO.
  static List<RoutinePanel> buildPanels({
    required int edad,
    required String condicionCronica,
    required double estaturaCm,
    required String genero,
  }) {
    final isMale = genero.toLowerCase().startsWith('h');
    final isSenior = edad >= 50;

    // Intensidad base por edad.
    int walkMinutes;
    if (edad >= 65) {
      walkMinutes = 20;
    } else if (isSenior) {
      walkMinutes = 25;
    } else if (edad >= 18) {
      walkMinutes = 30;
    } else {
      walkMinutes = 35;
    }

    // Ajuste por padecimiento crónico.
    final condition = condicionCronica.toLowerCase();
    if (condition.contains('diabetes')) {
      walkMinutes = (walkMinutes * 0.9).round();
    } else if (condition.contains('hipertens')) {
      walkMinutes = (walkMinutes * 0.8).round();
    } else if (condition.contains('colesterol') || condition.contains('otra')) {
      walkMinutes = (walkMinutes * 0.95).round();
    }

    final accent = isMale ? const Color(0xFF1565C0) : const Color(0xFFC2185B);

    return [
      RoutinePanel(
        title: 'Día 1 · Caminata base',
        subtitle:
            '$walkMinutes min · recorre ~${(walkMinutes / 60 * 4.5).toStringAsFixed(1)} km '
            '(zancada según ${estaturaCm.toStringAsFixed(0)} cm)',
        icon: Icons.directions_walk_rounded,
        color: accent,
        duration: '$walkMinutes min',
        exercises: [
          'Calentamiento: 3 min de caminata lenta y círculos de brazos.',
          'Camina a paso firme ${walkMinutes - 6} min sin quedarte sin aire.',
          'Enfriamiento: 3 min de caminata lenta y respiración profunda.',
          if (isSenior) 'Si te cansa, divide la caminata en 2 tandas cortas.',
        ],
      ),
      RoutinePanel(
        title:
            'Día 2 · ${isMale ? 'Fuerza con peso corporal' : 'Tono y equilibrio'}',
        subtitle: isSenior
            ? 'Fuerza suave sentado o con apoyo de silla'
            : 'Fuerza con peso corporal, 2 rondas',
        icon: Icons.fitness_center_rounded,
        color: accent,
        duration: '15-20 min',
        exercises: [
          'Sentadillas a media profundidad: 2×10 (usa silla de apoyo).',
          isMale
              ? 'Flexiones de brazos (pueden ser en pared): 2×8.'
              : 'Elevaciones de talones y brazos: 2×12.',
          'Puente de glúteos tendido: 2×10.',
          if (isSenior)
            'Equilibrio: párate sobre un pie 10 s con apoyo cercano, 2 veces por lado.'
          else
            'Plancha frontal: 2 series de 20 s.',
        ],
      ),
      RoutinePanel(
        title: 'Día 3 · Movilidad y estiramiento',
        subtitle: condition.contains('hipertens')
            ? 'Rutina suave, ideal para controlar la tensión'
            : 'Recuperación activa',
        icon: Icons.self_improvement_rounded,
        color: accent,
        duration: '12-15 min',
        exercises: [
          'Estiramientos de cuello, hombros y espalda: 30 s por zona.',
          'Movilidad de cadera y rodillas: 10 repeticiones lentas.',
          'Respiración diafragmática: 2 min sentado.',
          if (condition.contains('diabetes'))
            'Revisa tus pies después de ejercitarte y mantén hidratación.',
        ],
      ),
      RoutinePanel(
        title: 'Consejos según tu perfil',
        subtitle:
            '${isMale ? 'Hombre' : 'Mujer'} · $edad años · '
            '${condicionCronica == 'Ninguna' ? 'sin padecimiento crónico' : condicionCronica}',
        icon: Icons.tips_and_updates_rounded,
        color: accent,
        duration: 'Semana',
        exercises: [
          'Acumula al menos 150 min de actividad suave por semana.',
          'Toma agua antes, durante y después de cada sesión.',
          isSenior
              ? 'Prioriza equilibrio y fuerza 2 veces por semana para prevenir caídas.'
              : 'Aumenta la duración poco a poco, sin dolor.',
          'Registra tu actividad en la app para ver tu progreso semanal.',
        ],
      ),
    ];
  }

  /// Analiza las muestras guardadas en PostgreSQL (Firebase Data Connect)
  /// para formular recomendaciones de cuidado para adultos mayores (50+).
  static Future<SeniorActivityAnalysis> analyzeSeniorFromPostgres() async {
    try {
      final result = await ExampleConnector.instance
          .listMyHealthSamples()
          .execute();
      final samples = result.data.healthSamples;
      if (samples.isEmpty) return SeniorActivityAnalysis.unavailable();

      final avgSteps =
          samples.map((s) => s.steps).reduce((a, b) => a + b) / samples.length;
      final avgKm =
          samples.map((s) => s.distanceKm).reduce((a, b) => a + b) /
          samples.length;
      // Minutos activos estimados a 4.5 km/h de caminata.
      final avgActiveMinutes = (avgKm / 4.5) * 60;
      final avgWater =
          samples.map((s) => s.waterLiters).reduce((a, b) => a + b) /
          samples.length;

      final findings = <String>[];
      findings.add(
        'Promedio de ${avgSteps.toStringAsFixed(0)} pasos por día registrado '
        '(${samples.length} registros en PostgreSQL).',
      );
      if (avgSteps < 4000) {
        findings.add(
          'Tus pasos están por debajo de lo sugerido. Empieza con caminatas '
          'cortas de 10 minutos, 2 veces al día.',
        );
      } else if (avgSteps < 7000) {
        findings.add(
          'Buen punto de partida: agrega 5 minutos más a tu caminata diaria '
          'para avanzar hacia 7000 pasos.',
        );
      } else {
        findings.add(
          'Excelente nivel de actividad: maintén la constancia y añade '
          'ejercicios de fuerza y equilibrio 2 veces por semana.',
        );
      }
      if (avgWater < 1.2) {
        findings.add(
          'Tu consumo de agua registrado es bajo (~${avgWater.toStringAsFixed(1)} L). '
          'Busca llegar a 1.5 L al día salvo indicación médica distinta.',
        );
      }
      if (avgActiveMinutes < 20) {
        findings.add(
          'Se estiman ${avgActiveMinutes.toStringAsFixed(0)} minutos activos por día; '
          'la meta sugerida para mayores es acumular 30.',
        );
      }

      return SeniorActivityAnalysis(
        available: true,
        daysAnalyzed: samples.length,
        averageSteps: avgSteps,
        averageActiveMinutes: avgActiveMinutes,
        averageWaterLiters: avgWater,
        findings: findings,
      );
    } on Exception {
      // Data Connect no disponible: la sección se degrada con aviso.
      return SeniorActivityAnalysis.unavailable();
    }
  }

  static const List<SeniorCareTip> seniorCareTips = [
    SeniorCareTip(
      title: 'Prevención de caídas',
      description:
          'Practica equilibrio con apoyo (pararse sobre un pie sosteniéndose '
          'de una silla) y revisa que no haya alfombras suelias ni suelos mojados.',
      icon: Icons.elderly_rounded,
    ),
    SeniorCareTip(
      title: 'Fuerza dos veces por semana',
      description:
          'Ejercicios suaves con bandas elásticas o peso corporal conservan '
          'masa muscular y ayudan con la movilidad de rodillas y cadera.',
      icon: Icons.fitness_center_rounded,
    ),
    SeniorCareTip(
      title: 'Chequeos y vacunación al día',
      description:
          'Presión arterial, glucosa, vista y audición revisadas cada año; '
          'vacunas de influenza y neumococo según indicación médica.',
      icon: Icons.medical_services_rounded,
    ),
    SeniorCareTip(
      title: 'Alimentación con proteína',
      description:
          'Incluye proteína en cada comida (huevo, frijoles, pescado, pollo) '
          'y calcio + vitamina D para huesos fuertes.',
      icon: Icons.restaurant_rounded,
    ),
    SeniorCareTip(
      title: 'Vida social y mente activa',
      description:
          'Conversar, caminar acompañado, leer o hacer crucigramas protege '
          'el ánimo y la memoria.',
      icon: Icons.groups_rounded,
    ),
    SeniorCareTip(
      title: 'Sueño seguro',
      description:
          'Mantén horarios estables, luz natural por la mañana y evita '
          'siestas largas después de las 4 de la tarde.',
      icon: Icons.bedtime_rounded,
    ),
  ];
}
