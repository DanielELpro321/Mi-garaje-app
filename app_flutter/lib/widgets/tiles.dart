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
import 'common.dart';
import 'glass.dart';

/// Menú "···" discreto para las filas.
class MoreMenu extends StatelessWidget {
  const MoreMenu({super.key, required this.items, required this.onSelected});

  final List<(String, String)> items;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Más opciones',
    icon: const Icon(Icons.more_horiz_rounded, color: AppColors.muted),
    position: PopupMenuPosition.under,
    onSelected: onSelected,
    itemBuilder: (_) => [
      for (final (value, label) in items)
        PopupMenuItem(
          value: value,
          child: Text(
            label,
            style: TextStyle(
              color: value == 'delete' ? AppColors.red : AppColors.text,
            ),
          ),
        ),
    ],
  );
}

/// Fila de mantenimiento con anillo de progreso hasta el próximo servicio.
class ServiceRow extends StatelessWidget {
  const ServiceRow({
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
    final soon = service.isPeriodic && !overdue && remaining <= 300;
    final progress = service.isPeriodic
        ? (1 - remaining / math.max(service.intervalKm, 1)).clamp(0.0, 1.0)
        : 1.0;
    final color = !service.isPeriodic
        ? AppColors.muted
        : overdue
        ? AppColors.red
        : soon
        ? AppColors.orange
        : AppColors.green;
    return GlassRow(
      leading: ProgressRing(
        value: progress,
        color: color,
        size: 38,
        child: Icon(
          service.isPeriodic ? Icons.build_rounded : Icons.handyman_rounded,
          size: 15,
          color: color,
        ),
      ),
      title: service.name,
      subtitle: !service.isPeriodic
          ? 'Eventual · ${dateLabel(service.date)}'
          : overdue
          ? 'Vencido · cada ${fmtKm(service.intervalKm)}'
          : 'Faltan ${fmtKm(remaining)}',
      subtitleColor: overdue ? AppColors.red : null,
      trailing: actionable
          ? MoreMenu(
              items: [
                if (service.isPeriodic) ('done', 'Marcar realizado'),
                ('delete', 'Eliminar'),
              ],
              onSelected: (value) {
                if (value == 'done') actions.markServiceDone(service, vehicle);
                if (value == 'delete') actions.deleteService(service);
              },
            )
          : null,
    );
  }
}

/// Tarjeta compacta de SOAT / Tecnomecánica en Inicio.
class DocumentCard extends StatelessWidget {
  const DocumentCard({
    super.key,
    required this.kind,
    required this.document,
    required this.onTap,
  });

  final String kind;
  final VehicleDocument? document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final doc = document;
    final status = doc?.status();
    final color = status == null ? AppColors.muted : documentStatusColor(status);
    final days = doc?.daysLeft();
    final progress = days == null
        ? 0.0
        : (days / 365).clamp(0.0, 1.0).toDouble();
    return Semantics(
      button: true,
      label: doc == null ? 'Subir $kind' : 'Ver $kind',
      child: Panel(
        onTap: onTap,
        radius: 26,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(
                  kind == 'SOAT'
                      ? Icons.shield_outlined
                      : Icons.fact_check_outlined,
                  color: doc == null ? AppColors.accent : color,
                  size: 34,
                ),
                const Spacer(),
                if (doc == null)
                  const Icon(
                    Icons.add_circle_outline_rounded,
                    color: AppColors.accentBright,
                    size: 22,
                  )
                else
                  StatusDot(color),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              kind,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: -.3,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              doc == null
                  ? 'Subir $kind'
                  : switch (status!) {
                      DocumentStatus.expired => 'Vencido',
                      DocumentStatus.expiresToday => 'Vence hoy',
                      _ => days == null ? 'Vigente' : '$days días restantes',
                    },
              style: TextStyle(
                fontSize: 12.5,
                color: doc == null ? AppColors.muted : color,
                fontFeatures: tabular,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 3,
                child: Stack(
                  children: [
                    Container(color: Colors.white.withValues(alpha: .08)),
                    FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(color: color),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de documento en listas agrupadas.
class DocumentRow extends StatelessWidget {
  const DocumentRow({super.key, required this.document, required this.actions});

  final VehicleDocument document;
  final AppActions actions;

  @override
  Widget build(BuildContext context) {
    final color = documentStatusColor(document.status());
    return GlassRow(
      onTap: () => actions.viewDocument(document),
      leading: IconBadge(
        document.name == 'SOAT'
            ? Icons.shield_outlined
            : document.name == 'Tecnomecánica'
            ? Icons.fact_check_outlined
            : Icons.description_outlined,
        color: color,
      ),
      title: document.name,
      subtitle: 'Vence ${dateLabel(document.expiry)}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Pill(
            switch (document.status()) {
              DocumentStatus.expired => 'Vencido',
              DocumentStatus.expiresToday => 'Hoy',
              DocumentStatus.expiringSoon => 'Por vencer',
              DocumentStatus.valid => 'Vigente',
            },
            color,
          ),
          MoreMenu(
            items: [
              if (document.imagePath != null) ('photo', 'Ver foto'),
              ('edit', 'Actualizar'),
              ('delete', 'Eliminar'),
            ],
            onSelected: (value) {
              if (value == 'photo') actions.viewImage(document.imagePath!);
              if (value == 'edit') actions.editDocument(existing: document);
              if (value == 'delete') actions.deleteDocument(document);
            },
          ),
        ],
      ),
    );
  }
}

class FuelRow extends StatelessWidget {
  const FuelRow(this.entry, {super.key});

  final FuelEntry entry;

  @override
  Widget build(BuildContext context) => GlassRow(
    leading: const IconBadge(
      Icons.local_gas_station_rounded,
      color: AppColors.cyan,
    ),
    title: entry.station.isEmpty ? 'Tanqueada' : entry.station,
    subtitle: '${dateLabel(entry.date)} · ${fmtKm(entry.km)}',
    trailing: Text(
      money(entry.amount),
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 15,
        color: AppColors.text,
        fontFeatures: tabular,
      ),
    ),
  );
}

class ExpenseRow extends StatelessWidget {
  const ExpenseRow({super.key, required this.entry, required this.actions});

  final ExpenseEntry entry;
  final AppActions actions;

  @override
  Widget build(BuildContext context) => GlassRow(
    leading: const IconBadge(
      Icons.receipt_long_rounded,
      color: Color(0xFF8B5CF6),
    ),
    title: entry.description,
    subtitle: dateLabel(entry.date),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          money(entry.amount),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: AppColors.text,
            fontFeatures: tabular,
          ),
        ),
        MoreMenu(
          items: const [('delete', 'Eliminar')],
          onSelected: (value) {
            if (value == 'delete') actions.deleteExpense(entry);
          },
        ),
      ],
    ),
  );
}

class AlertRow extends StatelessWidget {
  const AlertRow(this.alert, {super.key});

  final GarageAlert alert;

  @override
  Widget build(BuildContext context) {
    final color = alert.level == AlertLevel.danger
        ? AppColors.red
        : AppColors.orange;
    return GlassRow(
      leading: IconBadge(Icons.priority_high_rounded, color: color),
      title: alert.title,
      subtitle: alert.subtitle,
      subtitleColor: Color.lerp(color, Colors.white, .15),
    );
  }
}
