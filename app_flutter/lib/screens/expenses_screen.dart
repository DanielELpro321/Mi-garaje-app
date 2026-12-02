import 'package:flutter/material.dart';

import '../dialogs/expense_dialog.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/tiles.dart';
import 'shared.dart';

/// Estadísticas de combustible y lista de gastos/reparaciones de la moto
/// seleccionada.
class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key, required this.actions});

  final AppActions actions;

  @override
  Widget build(BuildContext context) {
    final c = actions.controller;
    final vehicle = c.vehicle;
    final now = DateTime.now();
    final monthly = c.monthlyFuel(vehicle, now: now);
    final maxValue = monthly.fold<double>(1, (a, b) => a > b ? a : b);
    final expenses = c.expensesFor(vehicle).reversed.toList();
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(),
      children: [
        PageHeader(
          'Estadísticas',
          vehicle == null
              ? 'Resumen de tus gastos'
              : 'Resumen de ${vehicle.title}',
        ),
        const SizedBox(height: 24),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Combustible este mes',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 8),
              Text(
                money(monthly.last),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 150,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < monthly.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    heightFactor: (monthly[i] / maxValue).clamp(
                                      0.06,
                                      1,
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            AppColors.red,
                                            AppColors.red.withValues(
                                              alpha: 0.34,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                monthShort(
                                  DateTime(
                                    now.year,
                                    now.month - (monthly.length - 1) + i,
                                  ).month,
                                ),
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                'Cargas este mes',
                '${c.monthFuelCount(vehicle, now: now)}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MetricTile('Registros', '${c.fuelFor(vehicle).length}'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MetricTile(
                'Reparaciones mes',
                money(c.monthExpenseSpend(vehicle, now: now)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Panel(
          child: Row(
            children: [
              const Icon(Icons.local_gas_station_rounded, color: AppColors.red),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Precio configurado por galón: ${money(c.data.pricePerGallon)}',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        SectionTitle(
          'Gastos y reparaciones',
          action: 'Agregar',
          onAction: actions.addExpense,
        ),
        const SizedBox(height: 10),
        if (expenses.isEmpty)
          const EmptyCard('Aún no has registrado gastos')
        else
          for (final e in expenses)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ExpenseTile(entry: e, actions: actions),
            ),
      ],
    );
  }
}
