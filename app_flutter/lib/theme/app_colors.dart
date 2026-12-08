import 'package:flutter/material.dart';

/// Paleta de la app con variante clara y oscura. Los colores se leen en
/// tiempo de construcción según [AppColors.isDark], que la app ajusta antes
/// de dibujar cada cuadro (sigue al sistema o a la preferencia del usuario).
abstract final class AppColors {
  static bool isDark = true;

  static Color _p(Color dark, Color light) => isDark ? dark : light;

  // Fondo sólido y superficies
  static Color get background =>
      _p(const Color(0xFF000000), const Color(0xFFF2F3F7));
  static Color get surface =>
      _p(const Color(0xFF101114), const Color(0xFFFFFFFF));
  static Color get surface2 =>
      _p(const Color(0xFF1A1B20), const Color(0xFFF7F8FA));
  static Color get glassDark =>
      _p(const Color(0xFF0E0F13), const Color(0xFFFFFFFF));

  /// Relleno de las tarjetas de vidrio.
  static Color get glassFill =>
      _p(const Color(0x12FFFFFF), const Color(0xB8FFFFFF));

  /// Color del reflejo del borde.
  static Color get rim => _p(Colors.white, Colors.white);
  static Color get line => _p(const Color(0x1AFFFFFF), const Color(0x14000000));

  /// Base neutra para rellenos sutiles (blanco en oscuro, negro en claro).
  static Color get ink => _p(Colors.white, Colors.black);

  // Texto
  static Color get text => _p(const Color(0xFFF5F6FA), const Color(0xFF0B0C10));
  static Color get muted =>
      _p(const Color(0xFF8E93A0), const Color(0xFF6B7080));
  static Color get faint =>
      _p(const Color(0xFF55596A), const Color(0xFFA3A7B3));

  // Acento: azul eléctrico
  static Color get accent =>
      _p(const Color(0xFF4D7CFF), const Color(0xFF2F5BFF));
  static Color get accentBright =>
      _p(const Color(0xFF8FB0FF), const Color(0xFF2F5BFF));
  static Color get accentDeep =>
      _p(const Color(0xFF2E4BE8), const Color(0xFF1E3FD9));
  static Color get cyan => _p(const Color(0xFF3EE6FF), const Color(0xFF00A8CC));

  // Estados
  static Color get green =>
      _p(const Color(0xFF34E39A), const Color(0xFF0FA968));
  static Color get orange =>
      _p(const Color(0xFFFFB443), const Color(0xFFE08A00));
  static Color get red => _p(const Color(0xFFFF4D61), const Color(0xFFE5283F));
  static Color get violet =>
      _p(const Color(0xFF9B7BFF), const Color(0xFF7048E8));

  /// Alias heredado: antes el acento era rojo.
  static Color get redGlow => accentBright;

  static LinearGradient get accentGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [const Color(0xFF7FA2FF), accent, accentDeep],
    stops: const [0, .45, 1],
  );

  /// Tipografía técnica para etiquetas tipo HUD.
  static const monoFamily = 'Menlo';
  static const mono = ['Roboto Mono', 'monospace', 'Courier'];
}
