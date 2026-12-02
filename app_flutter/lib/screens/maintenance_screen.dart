import 'package:flutter/material.dart';

import '../dialogs/document_dialogs.dart';
import '../dialogs/maintenance_dialog.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/tiles.dart';
import 'shared.dart';

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key, required this.actions});

  final AppActions actions;

  @override
  Widget build(BuildContext context) {
    final c = actions.controller;
    final vehicle = c.vehicle;
    final services = c.servicesFor(vehicle);
    final docs = c.documentsFor(vehicle);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(),
      children: [
        const PageHeader(
          'Mantenimiento',
          'Cuida tu moto, kilómetro a kilómetro',
        ),
        const SizedBox(height: 24),
        if (vehicle == null)
          EmptyVehicleCard(actions: actions)
        else ...[
          Panel(
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0x223FB950),
                  child: Icon(Icons.speed_rounded, color: AppColors.green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${vehicle.km} km registrados',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Pill('${services.length} servicios', AppColors.red),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Plan de mantenimiento'),
          const SizedBox(height: 14),
          if (services.isEmpty)
            const EmptyCard('Todavía no tienes servicios programados')
          else
            for (final service in services)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: ServiceTile(
                  service: service,
                  vehicle: vehicle,
                  actions: actions,
                  actionable: true,
                ),
              ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: actions.addService,
            icon: const Icon(Icons.add),
            label: const Text('Registrar mantenimiento'),
          ),
          const SizedBox(height: 32),
          const SectionTitle('Documentos y vencimientos'),
          const SizedBox(height: 14),
          if (docs.isEmpty)
            const EmptyCard('Agrega SOAT, tecnomecánica u otro documento')
          else
            for (final d in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DocumentTile(document: d, actions: actions),
              ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => actions.editDocument(),
            icon: const Icon(Icons.add),
            label: const Text('Agregar documento'),
          ),
        ],
      ],
    );
  }
}
