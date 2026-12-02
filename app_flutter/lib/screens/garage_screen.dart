import 'package:flutter/material.dart';

import '../dialogs/document_dialogs.dart';
import '../dialogs/vehicle_dialogs.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/tiles.dart';
import 'shared.dart';

class GarageScreen extends StatelessWidget {
  const GarageScreen({super.key, required this.actions});

  final AppActions actions;

  @override
  Widget build(BuildContext context) {
    final c = actions.controller;
    final vehicles = c.data.vehicles;
    final vehicle = c.vehicle;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(),
      children: [
        PageHeader(
          'Mi garaje',
          '${vehicles.length} ${vehicles.length == 1 ? 'vehículo' : 'vehículos'}',
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: actions.addVehicle,
          icon: const Icon(Icons.add),
          label: const Text('Agregar vehículo'),
        ),
        const SizedBox(height: 16),
        if (vehicles.isEmpty)
          EmptyVehicleCard(actions: actions)
        else
          for (final item in vehicles)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _VehicleCard(
                vehicle: item,
                selected: item.id == vehicle?.id,
                actions: actions,
              ),
            ),
        if (vehicle != null) ...[
          const SizedBox(height: 8),
          const SectionTitle('Documentación'),
          const SizedBox(height: 10),
          for (final document in c.documentsFor(vehicle))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DocumentTile(document: document, actions: actions),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => actions.editDocument(),
            icon: const Icon(Icons.description_outlined),
            label: const Text('Agregar documento'),
          ),
        ],
      ],
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.selected,
    required this.actions,
  });

  final Vehicle vehicle;
  final bool selected;
  final AppActions actions;

  @override
  Widget build(BuildContext context) => Panel(
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => actions.controller.selectVehicle(vehicle.id),
      child: Row(
        children: [
          Container(
            width: 78,
            height: 84,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: AppColors.surface2,
              border: selected
                  ? Border.all(color: AppColors.red.withValues(alpha: .6))
                  : null,
            ),
            child: StoredImage(
              vehicle.imagePath ??
                  autoVehicleImage(vehicle.brand, vehicle.model),
              cacheWidth: 300,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.brand.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  vehicle.model,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${vehicle.year} · ${vehicle.cc} cc · ${vehicle.km} km',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                if (vehicle.plate.isNotEmpty)
                  Text(
                    'Placa ${vehicle.plate}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') actions.editVehicle(vehicle);
              if (value == 'delete') actions.deleteVehicle(vehicle);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Editar')),
              PopupMenuItem(value: 'delete', child: Text('Eliminar')),
            ],
          ),
        ],
      ),
    ),
  );
}
