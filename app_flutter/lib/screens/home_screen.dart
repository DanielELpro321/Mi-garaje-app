import 'package:flutter/material.dart';

import '../dialogs/document_dialogs.dart';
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
    final c = actions.controller;
    final vehicle = c.vehicle;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(top: 18),
      children: [
        _Greeting(actions: actions),
        const SizedBox(height: 26),
        if (vehicle == null)
          EmptyVehicleCard(actions: actions)
        else
          ..._vehicleSection(context, vehicle),
      ],
    );
  }

  List<Widget> _vehicleSection(BuildContext context, Vehicle vehicle) {
    final c = actions.controller;
    final services = c.servicesFor(vehicle)
      ..sort((a, b) {
        // Primero los periódicos más próximos, luego los eventuales.
        if (a.isPeriodic != b.isPeriodic) return a.isPeriodic ? -1 : 1;
        return a.remaining(vehicle.km).compareTo(b.remaining(vehicle.km));
      });
    final activity = c.fuelFor(vehicle)
      ..sort((a, b) => b.date.compareTo(a.date));
    final alerts = c.alertsFor(vehicle);
    final nextService = c.nextServiceKm(vehicle);

    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.title,
                  style: const TextStyle(
                    fontSize: 24,
                    height: 1.33,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${vehicle.year} · ${vehicle.cc} cc · ${vehicle.plate.isEmpty ? 'Sin placa' : vehicle.plate} · ${vehicle.km} km',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Pill(
            vehicle.km == 0 ? 'Nueva' : 'Activa',
            vehicle.km == 0 ? AppColors.red : AppColors.green,
          ),
        ],
      ),
      const SizedBox(height: 10),
      VehicleHero(
        vehicle: vehicle,
        onPick: () => actions.changeVehicleImage(vehicle),
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(child: _documentButton(vehicle, 'SOAT')),
          const SizedBox(width: 10),
          Expanded(child: _documentButton(vehicle, 'Tecnomecánica')),
        ],
      ),
      if (alerts.isNotEmpty) ...[
        const SizedBox(height: 20),
        const SectionTitle('Avisos'),
        const SizedBox(height: 10),
        for (final alert in alerts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AlertTile(alert),
          ),
      ],
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: MetricTile(
              'Próximo servicio',
              nextService == null ? '—' : '$nextService km',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MetricTile(
              'Combustible del mes',
              money(c.monthFuelSpend(vehicle)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: MetricTile('Consumo', c.consumption(vehicle))),
        ],
      ),
      const SizedBox(height: 24),
      const SectionTitle('Accesos rápidos'),
      const SizedBox(height: 12),
      Row(
        children: [
          _QuickAction(
            Icons.local_gas_station_rounded,
            'Combustible',
            actions.addFuel,
            highlighted: true,
          ),
          _QuickAction(Icons.build_rounded, 'Servicio', actions.addService),
          _QuickAction(
            Icons.bar_chart_rounded,
            'Gastos',
            () => actions.goToTab(3),
          ),
          _QuickAction(
            Icons.description_rounded,
            'Documentos',
            () => actions.editDocument(),
          ),
        ],
      ),
      const SizedBox(height: 24),
      SectionTitle(
        'Mantenimiento',
        action: 'Ver todo',
        onAction: () => actions.goToTab(2),
      ),
      const SizedBox(height: 10),
      if (services.isEmpty)
        const EmptyCard('Aún no has agregado servicios')
      else
        for (final service in services.take(2))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ServiceTile(
              service: service,
              vehicle: vehicle,
              actions: actions,
            ),
          ),
      const SizedBox(height: 18),
      const SectionTitle('Actividad reciente'),
      const SizedBox(height: 10),
      if (activity.isEmpty)
        const EmptyCard('Sin movimientos todavía')
      else
        for (final entry in activity.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FuelActivityTile(entry),
          ),
    ];
  }

  Widget _documentButton(Vehicle vehicle, String kind) {
    final hasDoc = actions.controller.documentOf(vehicle, kind) != null;
    return FilledButton.icon(
      onPressed: () => actions.openDocument(kind),
      icon: Icon(
        hasDoc ? Icons.visibility_rounded : Icons.upload_file_rounded,
        size: 18,
      ),
      label: Text(hasDoc ? 'Ver $kind' : 'Subir $kind'),
    );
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
    final owner = actions.controller.data.owner.trim();
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$hello,', style: const TextStyle(color: AppColors.muted)),
              Text(
                owner.isEmpty ? 'Tu garaje' : owner,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                dateLabel(todayIso()),
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        Glass(
          radius: 24,
          blur: 12,
          tint: AppColors.surface,
          opacity: .58,
          borderAlpha: .16,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => actions.goToTab(4),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(Icons.person_outline_rounded, size: 21),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(
    this.icon,
    this.label,
    this.onTap, {
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: .14),
                    Colors.white.withValues(alpha: .035),
                  ],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: .14)),
                boxShadow: [
                  BoxShadow(
                    color: (highlighted ? AppColors.red : Colors.black)
                        .withValues(alpha: highlighted ? .26 : .32),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 22,
                color: highlighted ? AppColors.redGlow : Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(color: AppColors.muted, fontSize: 10.5),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
