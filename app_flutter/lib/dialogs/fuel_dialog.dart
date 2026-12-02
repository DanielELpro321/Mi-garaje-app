import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/maintenance_voice.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'voice_dictation.dart';

extension FuelFlows on AppActions {
  Future<void> addFuel({bool startVoiceImmediately = false}) async {
    final vehicle = controller.vehicle;
    if (vehicle == null) {
      message('Agrega primero una moto.');
      return;
    }
    final saved = await showGlassDialog<FuelEntry>(
      builder: (_) => FuelVoiceDialog(
        vehicle: vehicle,
        defaultPrice: controller.data.pricePerGallon,
        voiceController: voiceController,
        startVoiceImmediately: startVoiceImmediately,
      ),
    );
    if (saved == null) return;
    await run(
      () => controller.addFuel(vehicle, saved),
      success: 'Combustible registrado',
    );
  }
}

class FuelVoiceDialog extends StatefulWidget {
  const FuelVoiceDialog({
    super.key,
    required this.vehicle,
    required this.defaultPrice,
    required this.voiceController,
    this.startVoiceImmediately = false,
  });

  final Vehicle vehicle;
  final double defaultPrice;
  final MaintenanceVoiceController voiceController;
  final bool startVoiceImmediately;

  @override
  State<FuelVoiceDialog> createState() => _FuelVoiceDialogState();
}

class _FuelVoiceDialogState extends State<FuelVoiceDialog>
    with VoiceDictation<FuelVoiceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  late final _price = TextEditingController(
    text: widget.defaultPrice.round().toString(),
  );
  late final _km = TextEditingController(text: '${widget.vehicle.km}');
  final _station = TextEditingController();
  DateTime _fuelDate = DateTime.now();
  String? _formError;

  @override
  MaintenanceVoiceController get voiceController => widget.voiceController;

  @override
  String get listeningMessage => 'Escuchando combustible...';

  @override
  String get idleButtonLabel => 'Dictar combustible';

  @override
  void initState() {
    super.initState();
    voiceMessage = 'Ejemplo: hoy pagué veinte mil pesos a 12.500 por galón a los 15.000 km';
    startVoiceOnOpen(widget.startVoiceImmediately);
  }

  @override
  void dispose() {
    disposeVoice();
    _amount.dispose();
    _price.dispose();
    _km.dispose();
    _station.dispose();
    super.dispose();
  }

  @override
  ({bool ok, String message}) interpretTranscript(String words) {
    final draft = parseFuelVoiceText(words);
    if (draft.amount != null) _amount.text = amountText(draft.amount!);
    if (draft.pricePerGallon != null) {
      _price.text = amountText(draft.pricePerGallon!);
    }
    if (draft.kilometers != null) _km.text = '${draft.kilometers}';
    if (draft.station != null) _station.text = draft.station!;
    _fuelDate = draft.date;
    return draft.amount == null
        ? (
            ok: false,
            message: 'No se detectó el monto. Revisa o vuelve a dictar.',
          )
        : (ok: true, message: 'Combustible interpretado. Revisa y guarda.');
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = parseAmount(_amount.text) ?? 0;
    final price = parseAmount(_price.text) ?? 0;
    final odometer = parseWholeNumber(_km.text) ?? -1;
    if (amount <= 0 || price <= 0) {
      setState(() => _formError = 'El monto y el precio deben ser positivos.');
      return;
    }
    if (odometer < widget.vehicle.km) {
      setState(
        () => _formError =
            'El kilometraje no puede ser menor a los ${widget.vehicle.km} km registrados.',
      );
      return;
    }
    Navigator.of(context).pop(
      FuelEntry(
        vehicleId: widget.vehicle.id,
        date: dateIso(_fuelDate),
        station: _station.text.trim(),
        amount: amount,
        pricePerGallon: price,
        km: odometer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassDialog(
    title: const Text('Registrar combustible'),
    content: SizedBox(
      width: double.maxFinite,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildVoicePanel(),
            const SizedBox(height: 14),
            AppTextField(
              _amount,
              'Total pagado (COP)',
              numeric: true,
              required: true,
            ),
            AppTextField(
              _price,
              'Precio por galón',
              numeric: true,
              required: true,
            ),
            AppTextField(
              _km,
              'Kilometraje del tablero',
              numeric: true,
              required: true,
            ),
            AppTextField(_station, 'Estación (opcional)'),
            DateField(
              label: 'Fecha de la carga',
              value: _fuelDate,
              onChanged: (d) => setState(() => _fuelDate = d),
            ),
            if (_formError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _formError!,
                  style: const TextStyle(color: AppColors.red, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Guardar')),
    ],
  );
}
