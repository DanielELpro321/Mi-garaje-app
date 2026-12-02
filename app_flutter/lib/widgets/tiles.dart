import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../dialogs/document_dialogs.dart';
import '../dialogs/expense_dialog.dart';
import '../dialogs/maintenance_dialog.dart';
import '../models/models.dart';
import '../state/garage_controller.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import 'glass.dart';

class ServiceTile extends StatelessWidget {
  const ServiceTile({
    super.key,
    required this.service,
    required this.vehicle,
    required this.actions,
    this.actionable = false,
  });

  final ServiceEntry service;
  final Vehicle vehicle;
  final AppActions actions;
  final bool actionable;

  @override
  Widget build(BuildContext context) {
    final remaining = service.remaining(vehicle.km);
    final overdue = service.isPeriodic && remaining <= 0;
    final progress = (1 - remaining / math.max(service.intervalKm, 1)).clamp(
      0.0,
      1.0,
    );
    final color = overdue ? AppColors.red : AppColors.green;
    return Panel(
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(Icons.build_rounded, size: 17, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  !service.isPeriodic
                      ? 'Eventual · ${dateLabel(service.date)}'
                      : overdue
                      ? 'Vencido · ${service.intervalKm} km'
                      : 'Faltan $remaining km',
                  style: TextStyle(
                    color: overdue ? AppColors.red : AppColors.muted,
                    fontSize: 12,
                  ),
                ),
                if (service.isPeriodic) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: AppColors.line,
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionable)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'done') actions.markServiceDone(service, vehicle);
                if (value == 'delete') actions.deleteService(service);
              },
              itemBuilder: (_) => [
                if (service.isPeriodic)
                  const PopupMenuItem(
                    value: 'done',
                    child: Text('Marcar realizado'),
                  ),
                const PopupMenuItem(value: 'delete', child: Text('Eliminar')),
              ],
            ),
        ],
      ),
    );
  }
}

class DocumentTile extends StatelessWidget {
  const DocumentTile({
    super.key,
    required this.document,
    required this.actions,
  });

  final VehicleDocument document;
  final AppActions actions;

  @override
  Widget build(BuildContext context) {
    final color = documentStatusColor(document.status());
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: color.withValues(alpha: 0.14),
                ),
                child: Icon(
                  document.name == 'SOAT'
                      ? Icons.verified_user_rounded
                      : Icons.fact_check_rounded,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Vence: ${longDateLabel(document.expiry)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Debajo de la fecha para no cortarla en pantallas
                    // angostas.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: color.withValues(alpha: 0.16),
                        border: Border.all(color: color.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        document.statusLabel(),
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (document.imagePath != null)
                IconButton(
                  tooltip: 'Ver foto',
                  onPressed: () => actions.viewImage(document.imagePath!),
                  icon: const Icon(
                    Icons.visibility_rounded,
                    size: 20,
                    color: AppColors.muted,
                  ),
                ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') actions.editDocument(existing: document);
                  if (value == 'delete') actions.deleteDocument(document);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Actualizar')),
                  PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                ],
              ),
            ],
          ),
          if (document.details.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              document.details,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class FuelActivityTile extends StatelessWidget {
  const FuelActivityTile(this.entry, {super.key});

  final FuelEntry entry;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        const Icon(
          Icons.local_gas_station_rounded,
          color: AppColors.red,
          size: 19,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.station.isEmpty ? 'Carga de combustible' : entry.station,
              ),
              Text(
                '${dateLabel(entry.date)} · ${entry.km} km',
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        Text(
          money(entry.amount),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class ExpenseTile extends StatelessWidget {
  const ExpenseTile({super.key, required this.entry, required this.actions});

  final ExpenseEntry entry;
  final AppActions actions;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: AppColors.red.withValues(alpha: .12),
          ),
          child: const Icon(
            Icons.build_rounded,
            color: AppColors.red,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.description,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                dateLabel(entry.date),
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        Text(
          money(entry.amount),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'delete') actions.deleteExpense(entry);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'delete', child: Text('Eliminar')),
          ],
        ),
      ],
    ),
  );
}

class AlertTile extends StatelessWidget {
  const AlertTile(this.alert, {super.key});

  final GarageAlert alert;

  @override
  Widget build(BuildContext context) {
    final color = alert.level == AlertLevel.danger
        ? AppColors.red
        : AppColors.orange;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  alert.subtitle,
                  style: TextStyle(color: color, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
