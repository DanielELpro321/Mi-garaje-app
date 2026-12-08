import 'package:flutter/material.dart';

import '../dialogs/document_dialogs.dart';
import '../dialogs/vehicle_dialogs.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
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
    final docs = c.documentsFor(vehicle);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(),
      children: [
        PageHeader(
          'Garaje',
          '${vehicles.length} ${vehicles.length == 1 ? 'vehículo' : 'vehículos'}',
          trailing: GlassIconButton(
            icon: Icons.add_rounded,
            tooltip: 'Agregar vehículo',
            onTap: actions.addVehicle,
          ),
        ),
        const SizedBox(height: 24),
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
          const SizedBox(height: 18),
          SectionTitle(
            'Documentación',
            action: 'Agregar',
            onAction: () => actions.editDocument(),
          ),
          const SizedBox(height: 12),
          if (docs.isEmpty)
            const EmptyCard(
              'Agrega SOAT, tecnomecánica u otro documento',
              icon: Icons.description_outlined,
            )
          else
            GroupedList(
              children: [
                for (final d in docs) DocumentRow(document: d, actions: actions),
              ],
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
    onTap: () => actions.controller.selectVehicle(vehicle.id),
    padding: const EdgeInsets.fromLTRB(16, 16, 6, 16),
    radius: 28,
    rimColor: selected ? AppColors.accentBright : null,
    glow: selected ? AppColors.accent : null,
    child: Row(
      children: [
        Container(
          width: 96,
          height: 76,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: RadialGradient(
              colors: [
                AppColors.accent.withValues(alpha: selected ? .35 : .18),
                Colors.transparent,
              ],
            ),
          ),
          child: StoredImage(
            vehicle.imagePath ?? autoVehicleImage(vehicle.brand, vehicle.model),
            cacheWidth: 300,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      vehicle.brand.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 8),
                    const StatusDot(AppColors.accentBright, size: 6),
                  ],
                ],
              ),
              const SizedBox(height: 3),
              Text(
                vehicle.model,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -.5,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                [
                  '${vehicle.year}',
                  '${vehicle.cc} cc',
                  fmtKm(vehicle.km),
                ].join('  ·  '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  fontFeatures: tabular,
                ),
              ),
            ],
          ),
        ),
        MoreMenu(
          items: const [('edit', 'Editar'), ('delete', 'Eliminar')],
          onSelected: (value) {
            if (value == 'edit') actions.editVehicle(vehicle);
            if (value == 'delete') actions.deleteVehicle(vehicle);
          },
        ),
      ],
    ),
  );
}
