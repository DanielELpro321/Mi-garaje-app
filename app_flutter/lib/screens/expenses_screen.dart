import 'package:flutter/material.dart';

import '../dialogs/expense_dialog.dart';
import '../dialogs/profile_dialogs.dart';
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
    final expenses = c.expensesFor(vehicle).reversed.toList();
    final previous = monthly.length > 1 ? monthly[monthly.length - 2] : 0.0;
    final delta = previous <= 0 ? null : (monthly.last - previous) / previous;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(),
      children: [
        PageHeader(
          'Gastos',
          vehicle == null ? 'Estadísticas' : vehicle.title,
        ),
        const SizedBox(height: 24),
        Glass(
          radius: 30,
          shadow: true,
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Gasolina este mes',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ),
                  if (delta != null)
                    Pill(
                      '${delta >= 0 ? '↑' : '↓'} ${(delta.abs() * 100).round()}%',
                      delta > 0 ? AppColors.orange : AppColors.green,
                      dot: false,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                money(monthly.last),
                style: const TextStyle(
                  fontSize: 40,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -1.5,
                  color: AppColors.text,
                  fontFeatures: tabular,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 150,
                child: _BarChart(values: monthly, now: now),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                'Cargas del mes',
                '${c.monthFuelCount(vehicle, now: now)}',
                icon: Icons.local_gas_station_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MetricTile(
                'Registros',
                '${c.fuelFor(vehicle).length}',
                icon: Icons.history_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MetricTile(
                'Reparaciones',
                money(c.monthExpenseSpend(vehicle, now: now)),
                icon: Icons.handyman_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GroupedList(
          children: [
            GlassRow(
              leading: const IconBadge(
                Icons.water_drop_outlined,
                color: AppColors.cyan,
              ),
              title: 'Precio del galón',
              trailing: Text(
                money(c.data.pricePerGallon),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 15,
                  fontFeatures: tabular,
                ),
              ),
              chevron: true,
              onTap: actions.editPrice,
            ),
          ],
        ),
        const SizedBox(height: 30),
        SectionTitle(
          'Gastos y reparaciones',
          action: 'Agregar',
          onAction: actions.addExpense,
        ),
        const SizedBox(height: 12),
        if (expenses.isEmpty)
          const EmptyCard(
            'Aún no has registrado gastos',
            icon: Icons.receipt_long_outlined,
          )
        else
          GroupedList(
            children: [
              for (final e in expenses) ExpenseRow(entry: e, actions: actions),
            ],
          ),
      ],
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.values, required this.now});

  final List<double> values;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final maxValue = values.fold<double>(1, (a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: (values[i] / maxValue).clamp(.05, 1),
                        child: _Bar(current: i == values.length - 1),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    monthShort(
                      DateTime(now.year, now.month - (values.length - 1) + i)
                          .month,
                    ),
                    style: TextStyle(
                      color: i == values.length - 1
                          ? AppColors.text
                          : AppColors.faint,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .6,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.current});

  final bool current;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      gradient: current
          ? const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.accentBright, AppColors.accentDeep],
            )
          : LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: .16),
                Colors.white.withValues(alpha: .05),
              ],
            ),
      border: Border.all(
        color: Colors.white.withValues(alpha: current ? .3 : .08),
        width: .8,
      ),
      boxShadow: current
          ? [
              BoxShadow(
                color: AppColors.accent.withValues(alpha: .5),
                blurRadius: 18,
                spreadRadius: -4,
              ),
            ]
          : null,
    ),
  );
}
