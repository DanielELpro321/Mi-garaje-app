import 'package:flutter/material.dart';

import '../dialogs/document_dialogs.dart';
import '../dialogs/maintenance_dialog.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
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
        const PageHeader('Servicio', 'Kilómetro a kilómetro'),
        const SizedBox(height: 24),
        if (vehicle == null)
          EmptyVehicleCard(actions: actions)
        else ...[
          () {
            final periodic = services.where((s) => s.isPeriodic);
            final overdue = periodic
                .where((s) => s.remaining(vehicle.km) <= 0)
                .length;
            final soon = periodic.where((s) {
              final r = s.remaining(vehicle.km);
              return r > 0 && r <= 300;
            }).length;
            final ok = periodic.length - overdue - soon;
            return Glass(
              radius: 30,
              shadow: true,
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Odómetro',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      text: fmtThousands(vehicle.km),
                      children: const [
                        TextSpan(
                          text: '  km',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontSize: 42,
                      height: 1.1,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1.6,
                      color: AppColors.text,
                      fontFeatures: tabular,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _Count(ok, 'Al día', AppColors.green),
                      _Count(soon, 'Pronto', AppColors.orange),
                      _Count(overdue, 'Vencidos', AppColors.red),
                    ],
                  ),
                ],
              ),
            );
          }(),
          const SizedBox(height: 28),
          const SectionTitle('Plan de mantenimiento'),
          const SizedBox(height: 12),
          if (services.isEmpty)
            const EmptyCard(
              'Todavía no tienes servicios programados',
              icon: Icons.build_outlined,
            )
          else
            GroupedList(
              children: [
                for (final s in services)
                  ServiceRow(
                    service: s,
                    vehicle: vehicle,
                    actions: actions,
                    actionable: true,
                  ),
              ],
            ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: actions.addService,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Registrar mantenimiento'),
          ),
          const SizedBox(height: 32),
          SectionTitle(
            'Documentos',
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

class _Count extends StatelessWidget {
  const _Count(this.value, this.label, this.color);

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Row(
      children: [
        StatusDot(color, size: 7),
        const SizedBox(width: 8),
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
            fontFeatures: tabular,
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
          ),
        ),
      ],
    ),
  );
}
