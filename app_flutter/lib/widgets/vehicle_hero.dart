import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import 'common.dart';
import 'glass.dart';

/// Imagen grande de la moto en Inicio.
class VehicleHero extends StatelessWidget {
  const VehicleHero({super.key, required this.vehicle, required this.onPick});

  final Vehicle vehicle;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final pickButton = Center(
      child: FilledButton.icon(
        onPressed: onPick,
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Elegir foto'),
      ),
    );
    final image =
        vehicle.imagePath ?? autoVehicleImage(vehicle.brand, vehicle.model);
    return SizedBox(
      height: 282,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: RadialGradient(
                  center: const Alignment(0, 0.25),
                  radius: 0.85,
                  colors: [
                    AppColors.red.withValues(alpha: 0.22),
                    const Color(0xFF171018).withValues(alpha: 0.20),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            width: 238,
            height: 238,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.red.withValues(alpha: 0.24),
                ),
                color: AppColors.red.withValues(alpha: 0.045),
              ),
            ),
          ),
          Positioned(
            width: 192,
            height: 192,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
            ),
          ),
          const Positioned.fill(
            child: CustomPaint(painter: _HeroGridPainter()),
          ),
          // Si la foto ya no existe, se ofrece elegir otra en vez de mostrar
          // una moto que no es la del usuario.
          StoredImage(image, cacheWidth: 1200, fallback: pickButton),
          Positioned(
            bottom: 2,
            child: Glass(
              radius: 20,
              blur: 14,
              tint: AppColors.background,
              opacity: .46,
              borderAlpha: .14,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                'TU MOTO, SIEMPRE A PUNTO',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .70),
                  fontSize: 9.5,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroGridPainter extends CustomPainter {
  const _HeroGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 0.7;
    for (var i = 0; i < 6; i++) {
      final x = size.width * (0.08 + i * 0.16);
      canvas.drawLine(
        Offset(x, size.height),
        Offset(size.width * (0.43 + i * 0.035), 0),
        paint,
      );
    }
    for (var i = 1; i < 5; i++) {
      final y = size.height * i / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
