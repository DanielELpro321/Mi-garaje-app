import 'package:flutter/material.dart';

import '../models/models.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

extension ExpenseFlows on AppActions {
  Future<void> addExpense() async {
    final vehicle = controller.vehicle;
    if (vehicle == null) {
      message('Agrega primero una moto.', isError: true);
      return;
    }
    final saved = await showGlassDialog<ExpenseEntry>(
      builder: (_) => ExpenseFormDialog(actions: this, vehicle: vehicle),
    );
    if (saved == null) return;
    await run(() => controller.addExpense(saved), success: 'Gasto registrado');
  }

  Future<void> deleteExpense(ExpenseEntry entry) async {
    final ok = await confirm(
      '¿Eliminar "${entry.description}"?',
      'Se borrará este gasto de ${money(entry.amount)}.',
    );
    if (!ok) return;
    await run(() => controller.deleteExpense(entry));
  }
}

class ExpenseFormDialog extends StatefulWidget {
  const ExpenseFormDialog({
    super.key,
    required this.actions,
    required this.vehicle,
  });

  final AppActions actions;
  final Vehicle vehicle;

  @override
  State<ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<ExpenseFormDialog> {
  final _desc = TextEditingController();
  final _amount = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _desc.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    if (_desc.text.trim().isEmpty) {
      widget.actions.message('Escribe la descripción.', isError: true);
      return;
    }
    final value = parseAmount(_amount.text) ?? 0;
    if (value <= 0) {
      widget.actions.message('Ingresa un monto válido.', isError: true);
      return;
    }
    Navigator.pop(
      context,
      ExpenseEntry(
        vehicleId: widget.vehicle.id,
        description: _desc.text.trim(),
        amount: value,
        date: dateIso(_date),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassDialog(
    title: const Text('Agregar gasto / reparación'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppTextField(_desc, 'Descripción (ej. pegar cables)'),
        AppTextField(_amount, 'Monto (COP)', numeric: true),
        DateField(
          label: 'Fecha',
          value: _date,
          onChanged: (d) => setState(() => _date = d),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Guardar')),
    ],
  );
}
