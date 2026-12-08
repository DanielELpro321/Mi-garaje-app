import 'package:flutter/material.dart';

import '../dialogs/document_dialogs.dart';
import '../dialogs/expense_dialog.dart';
import '../dialogs/fuel_dialog.dart';
import '../dialogs/maintenance_dialog.dart';
import '../dialogs/vehicle_dialogs.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/tiles.dart';
import '../widgets/vehicle_hero.dart';
import 'shared.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.actions});

  final AppActions actions;

  @override
  Widget build(BuildContext context) {
    final vehicle = actions.controller.vehicle;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(top: 14),
      children: [
        _Greeting(actions: actions),
        const SizedBox(height: 24),
        if (vehicle == null)
          EmptyVehicleCard(actions: actions)
        else
          ..._vehicleSection(vehicle),
      ],
    );
  }

  List<Widget> _vehicleSection(Vehicle vehicle) {
    final c = actions.controller;
    final services = c.servicesFor(vehicle)
      ..sort((a, b) {
        if (a.isPeriodic != b.isPeriodic) return a.isPeriodic ? -1 : 1;
        return a.remaining(vehicle.km).compareTo(b.remaining(vehicle.km));
      });
    final activity = c.fuelFor(vehicle)
      ..sort((a, b) => b.date.compareTo(a.date));
    final alerts = c.alertsFor(vehicle);
    final nextService = c.nextServiceKm(vehicle);
    final consumption = c.consumption(vehicle);

    return [
      VehicleHero(
        vehicle: vehicle,
        onPick: () => actions.changeVehicleImage(vehicle),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          for (final kind in const ['SOAT', 'Tecnomecánica']) ...[
            if (kind != 'SOAT') const SizedBox(width: 12),
            Expanded(
              child: DocumentCard(
                kind: kind,
                document: c.documentOf(vehicle, kind),
                onTap: () => actions.openDocument(kind),
              ),
            ),
          ],
        ],
      ),
      if (alerts.isNotEmpty) ...[
        const SizedBox(height: 28),
        const SectionTitle('Avisos'),
        const SizedBox(height: 12),
        GroupedList(children: [for (final a in alerts) AlertRow(a)]),
      ],
      const SizedBox(height: 28),
      const SectionTitle('Acciones'),
      const SizedBox(height: 12),
      Row(
        children: [
          _QuickAction(
            Icons.local_gas_station_rounded,
            'Tanquear',
            actions.addFuel,
            primary: true,
          ),
          _QuickAction(Icons.build_rounded, 'Servicio', actions.addService),
          _QuickAction(
            Icons.receipt_long_rounded,
            'Gasto',
            actions.addExpense,
          ),
          _QuickAction(
            Icons.description_rounded,
            'Documento',
            () => actions.editDocument(),
          ),
        ],
      ),
      const SizedBox(height: 28),
      const SectionTitle('Resumen'),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: MetricTile(
              'Próx. servicio',
              nextService == null
                  ? '—'
                  : nextService == 0
                  ? 'Ya toca'
                  : fmtThousands(nextService),
              unit: nextService == null || nextService == 0 ? null : 'km',
              icon: Icons.speed_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MetricTile(
              'Gasolina del mes',
              money(c.monthFuelSpend(vehicle)),
              icon: Icons.local_gas_station_outlined,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MetricTile(
              'Consumo',
              consumption,
              icon: Icons.eco_outlined,
            ),
          ),
        ],
      ),
      const SizedBox(height: 28),
      SectionTitle(
        'Mantenimiento',
        action: 'Ver todo',
        onAction: () => actions.goToTab(2),
      ),
      const SizedBox(height: 12),
      if (services.isEmpty)
        const EmptyCard(
          'Aún no has agregado servicios',
          icon: Icons.build_outlined,
        )
      else
        GroupedList(
          children: [
            for (final s in services.take(3))
              ServiceRow(service: s, vehicle: vehicle, actions: actions),
          ],
        ),
      const SizedBox(height: 28),
      const SectionTitle('Actividad reciente'),
      const SizedBox(height: 12),
      if (activity.isEmpty)
        const EmptyCard(
          'Sin movimientos todavía',
          icon: Icons.timeline_rounded,
        )
      else
        GroupedList(children: [for (final e in activity.take(3)) FuelRow(e)]),
    ];
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.actions});

  final AppActions actions;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hello = now.hour < 12
        ? 'Buenos días'
        : now.hour < 19
        ? 'Buenas tardes'
        : 'Buenas noches';
    final data = actions.controller.data;
    final owner = data.owner.trim().split(RegExp(r'\s+')).first;
    return PageHeader(
      owner.isEmpty ? hello : '$hello, $owner',
      weekdayLabel(now),
      trailing: Pressable(
        onTap: () => actions.goToTab(4),
        scale: .9,
        child: AvatarCircle(
          path: data.avatarPath,
          name: data.owner,
          size: 46,
          fontSize: 15,
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.icon, this.label, this.onTap, {this.primary = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Pressable(
      onTap: onTap,
      scale: .92,
      child: Column(
        children: [
          Glass(
            radius: 24,
            tint: primary ? AppColors.accent : Colors.white,
            opacity: primary ? .38 : .055,
            highlight: primary ? .14 : .06,
            borderAlpha: primary ? .26 : .16,
            glow: primary ? AppColors.accent : null,
            child: SizedBox(
              width: 62,
              height: 62,
              child: Icon(
                icon,
                size: 25,
                color: primary ? Colors.white : AppColors.text,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}
