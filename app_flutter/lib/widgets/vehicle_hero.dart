import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'common.dart';
import 'glass.dart';

/// Tarjeta principal de Inicio: la moto sobre una plataforma con rejilla
/// en perspectiva y marcos tipo HUD, con sus datos clave debajo.
class VehicleHero extends StatelessWidget {
  const VehicleHero({super.key, required this.vehicle, required this.onPick});

  final Vehicle vehicle;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final image =
        vehicle.imagePath ?? autoVehicleImage(vehicle.brand, vehicle.model);
    final pickButton = Center(
      child: OutlinedButton.icon(
        onPressed: onPick,
        icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
        label: const Text('Elegir foto'),
      ),
    );
    return Glass(
      radius: 34,
      shadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HudLabel(vehicle.brand),
                      const SizedBox(height: 6),
                      Text(
                        vehicle.model.isEmpty ? vehicle.title : vehicle.model,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 32,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.2,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
                if (vehicle.plate.isNotEmpty) _Plate(vehicle.plate),
              ],
            ),
          ),
          SizedBox(
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: _GridFloorPainter()),
                ),
                const Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(22, 14, 22, 14),
                    child: CustomPaint(painter: _HudCornersPainter()),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(30, 18, 30, 16),
                    child: GestureDetector(
                      onLongPress: onPick,
                      child: StoredImage(
                        image,
                        cacheWidth: 1200,
                        fallback: pickButton,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(height: .6, color: AppColors.line),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: _Stat(
                      'Odómetro',
                      fmtThousands(vehicle.km),
                      unit: 'km',
                    ),
                  ),
                  const _Divider(),
                  Expanded(
                    flex: 3,
                    child: _Stat('Motor', '${vehicle.cc}', unit: 'cc'),
                  ),
                  const _Divider(),
                  Expanded(flex: 3, child: _Stat('Año', '${vehicle.year}')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.unit});

  final String label;
  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HudLabel(label, size: 10),
      const SizedBox(height: 6),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(
          TextSpan(
            text: value,
            children: [
              if (unit != null)
                TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
            ],
          ),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: -.6,
            color: AppColors.text,
            fontFeatures: tabular,
          ),
        ),
      ),
    ],
  );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Container(
    width: .6,
    margin: const EdgeInsets.symmetric(horizontal: 14),
    color: AppColors.line,
  );
}

/// Placa como una chapa técnica.
class _Plate extends StatelessWidget {
  const _Plate(this.plate);

  final String plate;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      color: AppColors.ink.withValues(alpha: .05),
      border: Border.all(
        color: AppColors.ink.withValues(alpha: .16),
        width: .8,
      ),
    ),
    child: Text(
      plate.toUpperCase(),
      style: TextStyle(
        fontSize: 13,
        letterSpacing: 2.2,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
        fontFamily: AppColors.monoFamily,
        fontFamilyFallback: AppColors.mono,
      ),
    ),
  );
}

/// Rejilla en perspectiva (plataforma) que se desvanece hacia arriba.
class _GridFloorPainter extends CustomPainter {
  const _GridFloorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final horizon = size.height * .52;
    final bottom = size.height;
    final cx = size.width / 2;
    final rect = Rect.fromLTRB(0, horizon, size.width, bottom);
    final paint = Paint()
      ..strokeWidth = .7
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.accent.withValues(alpha: 0),
          AppColors.accent.withValues(alpha: AppColors.isDark ? .35 : .25),
        ],
      ).createShader(rect);
    for (var i = -8; i <= 8; i++) {
      canvas.drawLine(
        Offset(cx + i * 6.0, horizon),
        Offset(cx + i * size.width * .16, bottom),
        paint,
      );
    }
    for (var i = 1; i <= 6; i++) {
      final t = i / 6;
      final y = horizon + (bottom - horizon) * t * t;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    // Resplandor elíptico bajo la moto.
    final r = size.width * .32;
    canvas
      ..save()
      ..translate(cx, size.height * .86)
      ..scale(1, 16 / r)
      ..drawCircle(
        Offset.zero,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.accent.withValues(alpha: AppColors.isDark ? .55 : .25),
              AppColors.accent.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Esquinas de visor tipo HUD.
class _HudCornersPainter extends CustomPainter {
  const _HudCornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const l = 14.0;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.ink.withValues(alpha: .28);
    final w = size.width;
    final h = size.height;
    for (final path in [
      Path()
        ..moveTo(0, l)
        ..lineTo(0, 0)
        ..lineTo(l, 0),
      Path()
        ..moveTo(w - l, 0)
        ..lineTo(w, 0)
        ..lineTo(w, l),
      Path()
        ..moveTo(0, h - l)
        ..lineTo(0, h)
        ..lineTo(l, h),
      Path()
        ..moveTo(w - l, h)
        ..lineTo(w, h)
        ..lineTo(w, h - l),
    ]) {
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
