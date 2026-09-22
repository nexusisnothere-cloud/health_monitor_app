import 'package:flutter/material.dart';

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

  /// Opciones que la persona puede elegir en "Personalización".
  static const List<Color> seedChoices = [
    Color(0xFF00696B),
    maleAccent,
    femaleAccent,
    seniorAccent,
    Color(0xFF2E7D32),
    Color(0xFFEF6C00),
    Color(0xFFC62828),
    Color(0xFF4527A0),
  ];

  /// Acento según el perfil de la persona usuaria. La regla de 50+ se
  /// aplica primero porque no depende del género.
  static Color accentFor({required bool isFemale, required bool isSenior}) {
    if (isSenior) return seniorAccent;
    return isFemale ? femaleAccent : maleAccent;
  }

  static String nameOf(Color color) {
    if (color == seed) return 'Verde menta';
    if (color == maleAccent) return 'Azul océano';
    if (color == femaleAccent) return 'Rosa magenta';
    if (color == seniorAccent) return 'Terracota';
    if (color == success) return 'Verde bosque';
    if (color == warning) return 'Naranja';
    if (color == danger) return 'Rojo';
    if (color == seedChoices.last) return 'Uva';
    return 'Color personalizado';
  }
}
