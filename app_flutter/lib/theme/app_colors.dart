import 'package:flutter/material.dart';

/// Paleta "Liquid Glass" oscura: negro profundo, vidrio translúcido y un
/// solo acento azul iónico. El rojo queda solo para estados de peligro.
abstract final class AppColors {
  // Fondo y superficies
  static const background = Color(0xFF040509);
  static const surface = Color(0xFF10131B);
  static const surface2 = Color(0xFF181C26);
  static const glassDark = Color(0xFF0B0E15);
  static const line = Color(0x1FFFFFFF);

  // Texto
  static const text = Color(0xFFF3F5FA);
  static const muted = Color(0xFF8D95A8);
  static const faint = Color(0xFF5C6375);

  // Acento
  static const accent = Color(0xFF6C8CFF);
  static const accentBright = Color(0xFF9DB4FF);
  static const accentDeep = Color(0xFF4A5EF0);
  static const cyan = Color(0xFF5FE3FF);

  // Estados
  static const green = Color(0xFF3EE0A0);
  static const orange = Color(0xFFFFB547);
  static const red = Color(0xFFFF5D6E);

  /// Alias heredado: antes el acento era rojo.
  static const redGlow = accentBright;

  static const accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentBright, accent, accentDeep],
    stops: [0, .45, 1],
  );
}
