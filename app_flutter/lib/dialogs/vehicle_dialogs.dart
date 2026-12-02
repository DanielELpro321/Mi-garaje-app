import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/image_picking.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/image_picker_row.dart';

class VehicleFormResult {
  const VehicleFormResult({
    required this.brand,
    required this.model,
    required this.year,
    required this.cc,
    required this.km,
    required this.plate,
    required this.imagePath,
  });

  final String brand;
  final String model;
  final int year;
  final int cc;
  final int km;
  final String plate;
  final String? imagePath;
}

extension VehicleFlows on AppActions {
  Future<void> addVehicle() async {
    final picks = <String>[];
    final result = await showGlassDialog<VehicleFormResult>(
      builder: (_) => VehicleFormDialog(actions: this, picks: picks),
    );
    await _discardUnusedPicks(picks, result?.imagePath);
    if (result == null) return;
    await run(
      () => controller.addVehicle(
        Vehicle(
          brand: result.brand,
          model: result.model,
          year: result.year,
          cc: result.cc,
          km: result.km,
          plate: result.plate,
          imagePath: result.imagePath,
        ),
      ),
    );
  }

  Future<void> editVehicle(Vehicle vehicle) async {
    final picks = <String>[];
    final result = await showGlassDialog<VehicleFormResult>(
      builder: (_) =>
          VehicleFormDialog(actions: this, picks: picks, initial: vehicle),
    );
    if (result == null) {
      await _discardUnusedPicks(picks, null);
      return;
    }
    final previousImage = vehicle.imagePath;
    vehicle
      ..brand = result.brand
      ..model = result.model
      ..year = result.year
      ..cc = result.cc
      ..km = result.km
      ..plate = result.plate
      ..imagePath = result.imagePath;
    await run(
      () => controller.updateVehicle(vehicle, previousImage: previousImage),
    );
    await _discardUnusedPicks(picks, result.imagePath);
  }

  Future<void> changeVehicleImage(Vehicle vehicle) async {
    final path = await pickImage(ImagePurpose.vehicle);
    if (path == null) return;
    await run(() => controller.setVehicleImage(vehicle, path));
  }

  Future<void> deleteVehicle(Vehicle vehicle) async {
    final ok = await confirm(
      '¿Eliminar ${vehicle.title}?',
      'También se eliminarán sus cargas, servicios, gastos y documentos.',
    );
    if (!ok) return;
    await run(() => controller.deleteVehicle(vehicle));
  }

  /// Borra las fotos elegidas en un formulario que no se usaron al final.
  Future<void> _discardUnusedPicks(List<String> picks, String? kept) async {
    for (final p in picks) {
      if (p != kept) await controller.discardImageIfUnused(p);
    }
  }
}

class VehicleFormDialog extends StatefulWidget {
  const VehicleFormDialog({
    super.key,
    required this.actions,
    required this.picks,
    this.initial,
  });

  final AppActions actions;

  /// Fotos elegidas durante el formulario (para limpiar las no usadas).
  final List<String> picks;
  final Vehicle? initial;

  @override
  State<VehicleFormDialog> createState() => _VehicleFormDialogState();
}

class _VehicleFormDialogState extends State<VehicleFormDialog> {
  final _form = GlobalKey<FormState>();
  late final Vehicle? _initial = widget.initial;
  late final _brand = TextEditingController(text: _initial?.brand ?? '');
  late final _model = TextEditingController(text: _initial?.model ?? '');
  late final _year = TextEditingController(
    text: '${_initial?.year ?? DateTime.now().year}',
  );
  late final _cc = TextEditingController(text: '${_initial?.cc ?? 150}');
  late final _km = TextEditingController(text: '${_initial?.km ?? 0}');
  late final _plate = TextEditingController(text: _initial?.plate ?? '');

  /// Foto propia (no la automática de modelos conocidos).
  late String? _imagePath = _customImage(widget.initial);
  bool _busy = false;

  static String? _customImage(Vehicle? v) {
    if (v == null) return null;
    return v.imagePath == autoVehicleImage(v.brand, v.model)
        ? null
        : v.imagePath;
  }

  @override
  void dispose() {
    for (final c in [_brand, _model, _year, _cc, _km, _plate]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _busy = true);
    final path = await widget.actions.pickImage(ImagePurpose.vehicle);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (path != null) {
        widget.picks.add(path);
        _imagePath = path;
      }
    });
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final y = parseWholeNumber(_year.text) ?? 0;
    final c = parseWholeNumber(_cc.text) ?? 0;
    final k = parseWholeNumber(_km.text) ?? -1;
    if (y < 1950 || y > DateTime.now().year + 1 || c <= 0 || k < 0) {
      widget.actions.message(
        'Revisa año, cilindraje y kilometraje.',
        isError: true,
      );
      return;
    }
    final brand = _brand.text.trim();
    final model = _model.text.trim();
    Navigator.pop(
      context,
      VehicleFormResult(
        brand: brand,
        model: model,
        year: y,
        cc: c,
        km: k,
        plate: _plate.text.trim().toUpperCase(),
        // La foto elegida por el usuario tiene prioridad sobre la automática.
        imagePath: _imagePath ?? autoVehicleImage(brand, model),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassDialog(
    title: Text(_initial == null ? 'Agregar vehículo' : 'Editar vehículo'),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(_brand, 'Marca', required: true),
          AppTextField(_model, 'Modelo', required: true),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  _year,
                  'Año',
                  numeric: true,
                  required: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppTextField(
                  _cc,
                  'Cilindraje (cc)',
                  numeric: true,
                  required: true,
                ),
              ),
            ],
          ),
          AppTextField(
            _km,
            'Kilometraje actual',
            numeric: true,
            required: true,
          ),
          AppTextField(
            _plate,
            _initial == null ? 'Placa (opcional)' : 'Placa',
            capitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 8),
          ImagePickerRow(
            path: _imagePath,
            busy: _busy,
            title: 'Imagen de la moto',
            emptyHint: 'Opcional. Se asigna automáticamente para Yamaha R15.',
            onPick: _pick,
            onClear: () => setState(() => _imagePath = null),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Guardar'),
      ),
    ],
  );
}
