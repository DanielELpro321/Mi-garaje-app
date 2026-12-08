import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'common.dart';
import 'glass.dart';

/// Tarjeta principal de Inicio: la moto flotando sobre un halo, con sus
/// datos clave debajo.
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
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.brand.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vehicle.model.isEmpty ? vehicle.title : vehicle.model,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 30,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              if (vehicle.plate.isNotEmpty) _Plate(vehicle.plate),
            ],
          ),
          SizedBox(
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Halo de luz detrás de la moto.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, .1),
                        radius: .75,
                        colors: [
                          AppColors.accent.withValues(alpha: .38),
                          AppColors.accentDeep.withValues(alpha: .08),
                          Colors.transparent,
                        ],
                        stops: const [0, .55, 1],
                      ),
                    ),
                  ),
                ),
                // Piso: elipse de luz bajo las ruedas.
                Positioned(
                  bottom: -100,
                  child: Transform.scale(
                    scaleY: .14,
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.cyan.withValues(alpha: .45),
                            AppColors.accent.withValues(alpha: .12),
                            Colors.transparent,
                          ],
                          stops: const [0, .5, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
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
          const SizedBox(height: 16),
          IntrinsicHeight(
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
                Expanded(flex: 3, child: _Stat('Modelo', '${vehicle.year}')),
              ],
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
      Text(
        label,
        style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
      ),
      const SizedBox(height: 4),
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
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
            ],
          ),
          style: const TextStyle(
            fontSize: 21,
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

/// Placa como una pequeña chapa de vidrio.
class _Plate extends StatelessWidget {
  const _Plate(this.plate);

  final String plate;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(9),
      color: Colors.white.withValues(alpha: .07),
      border: Border.all(color: Colors.white.withValues(alpha: .18), width: .8),
    ),
    child: Text(
      plate.toUpperCase(),
      style: const TextStyle(
        fontSize: 13,
        letterSpacing: 2,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
        fontFeatures: tabular,
      ),
    ),
  );
}
