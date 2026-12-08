import 'package:flutter/material.dart';

import '../dialogs/vehicle_dialogs.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Padding común de las pantallas; deja espacio abajo para la barra flotante.
EdgeInsets screenPadding({double top = 20}) =>
    EdgeInsets.fromLTRB(20, top, 20, 150);

class EmptyVehicleCard extends StatelessWidget {
  const EmptyVehicleCard({super.key, required this.actions});

  final AppActions actions;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 34,
    shadow: true,
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IconBadge(Icons.two_wheeler_rounded, size: 52),
        const SizedBox(height: 22),
        const Text(
          'Tu garaje empieza aquí',
          style: TextStyle(
            fontSize: 26,
            height: 1.15,
            fontWeight: FontWeight.w700,
            letterSpacing: -.8,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Agrega tu moto para registrar combustible, servicios y documentos.',
          style: TextStyle(color: AppColors.muted, fontSize: 15, height: 1.4),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: actions.addVehicle,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Agregar mi primera moto'),
          ),
        ),
      ],
    ),
  );
}
