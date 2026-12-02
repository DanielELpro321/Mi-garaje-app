import 'package:flutter/material.dart';

import '../dialogs/vehicle_dialogs.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../widgets/glass.dart';

/// Padding común de las pantallas; deja espacio abajo para la barra flotante.
EdgeInsets screenPadding({double top = 20}) =>
    EdgeInsets.fromLTRB(18, top, 18, 140);

class EmptyVehicleCard extends StatelessWidget {
  const EmptyVehicleCard({super.key, required this.actions});

  final AppActions actions;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.two_wheeler_rounded, color: AppColors.red, size: 34),
        const SizedBox(height: 12),
        const Text(
          'Tu garaje empieza aquí',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Agrega tu moto para registrar combustible, servicios y documentos.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: actions.addVehicle,
          icon: const Icon(Icons.two_wheeler_rounded),
          label: const Text('Agregar mi primera moto'),
        ),
      ],
    ),
  );
}
