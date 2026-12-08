import 'package:material_ui/material_ui.dart';

/// Paleta de la aplicación. Un color semilla de marca y acentos por perfil:
/// masculino, femenino y adulto mayor (50+).
class AppColors {
  AppColors._();

  /// Color semilla por defecto (verde azulado de salud).
  static const Color seed = Color(0xFF00696B);

  /// Acento para el perfil masculino.
  static const Color maleAccent = Color(0xFF00629E);

  /// Acento para el perfil femenino.
  static const Color femaleAccent = Color(0xFFB3245C);

  /// Acento para adultos mayores (50+), sin importar el género.
  static const Color seniorAccent = Color(0xFF7A4F2B);

  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFEF6C00);
  static const Color danger = Color(0xFFC62828);

  /// Colores de las fases del sueño.
  static const Color sleepDeep = Color(0xFF00695C);
  static const Color sleepLight = Color(0xFF4DB6AC);
  static const Color sleepRem = Color(0xFF5C6BC0);
  static const Color sleepAwake = Color(0xFFBDBDBD);

  /// Opciones que la persona puede elegir en "Personalización". Paleta
  /// extendida en v9: 12 colores con nombre propio, más el selector libre.
  static const List<Color> seedChoices = [
    Color(0xFF00696B), // Verde menta
    maleAccent, //        Azul océano
    femaleAccent, //      Rosa magenta
    seniorAccent, //      Terracota
    Color(0xFF2E7D32), // Verde bosque
    Color(0xFFEF6C00), // Naranja
    Color(0xFFC62828), // Rojo
    Color(0xFF4527A0), // Uva
    Color(0xFF00838F), // Aguamarina
    Color(0xFF303F9F), // Añil
    Color(0xFFAD1457), // Granate
    Color(0xFF558B2F), // Oliva
    Color(0xFFF9A825), // Oro
    Color(0xFF455A64), // Pizarra
  ];

  /// Acento según el perfil de la persona usuaria. La regla de 50+ se
  /// aplica primero porque no depende del género.
  static Color accentFor({required bool isFemale, required bool isSenior}) {
    if (isSenior) return seniorAccent;
    return isFemale ? femaleAccent : maleAccent;
  }

  static const Map<int, String> _names = {
    0xFF00696B: 'Verde menta',
    0xFF00629E: 'Azul océano',
    0xFFB3245C: 'Rosa magenta',
    0xFF7A4F2B: 'Terracota',
    0xFF2E7D32: 'Verde bosque',
    0xFFEF6C00: 'Naranja',
    0xFFC62828: 'Rojo',
    0xFF4527A0: 'Uva',
    0xFF00838F: 'Aguamarina',
    0xFF303F9F: 'Añil',
    0xFFAD1457: 'Granate',
    0xFF558B2F: 'Oliva',
    0xFFF9A825: 'Oro',
    0xFF455A64: 'Pizarra',
  };

  static String nameOf(Color color) =>
      _names[color.toARGB32()] ?? 'Color personalizado';
}
