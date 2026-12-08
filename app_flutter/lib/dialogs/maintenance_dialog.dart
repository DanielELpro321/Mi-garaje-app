import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/maintenance_voice.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'voice_dictation.dart';

extension MaintenanceFlows on AppActions {
  Future<void> addService({bool startVoiceImmediately = false}) async {
    final vehicle = controller.vehicle;
    if (vehicle == null) {
      message('Agrega primero una moto.');
      return;
    }
    final saved = await showGlassDialog<ServiceEntry>(
      builder: (_) => MaintenanceServiceDialog(
        vehicle: vehicle,
        voiceController: voiceController,
        startVoiceImmediately: startVoiceImmediately,
      ),
    );
    if (saved == null) return;
    await run(
      () => controller.addService(saved),
      success: 'Mantenimiento registrado',
    );
  }

  Future<void> markServiceDone(ServiceEntry service, Vehicle vehicle) => run(
    () => controller.markServiceDone(service, vehicle),
    success: 'Servicio actualizado',
  );

  Future<void> deleteService(ServiceEntry service) async {
    final ok = await confirm(
      '¿Eliminar "${service.name}"?',
      'Se borrará este mantenimiento del plan.',
    );
    if (!ok) return;
    await run(() => controller.deleteService(service));
  }
}

class MaintenanceServiceDialog extends StatefulWidget {
  const MaintenanceServiceDialog({
    super.key,
    required this.vehicle,
    required this.voiceController,
    this.startVoiceImmediately = false,
  });

  final Vehicle vehicle;
  final MaintenanceVoiceController voiceController;
  final bool startVoiceImmediately;

  @override
  State<MaintenanceServiceDialog> createState() =>
      _MaintenanceServiceDialogState();
}

class _MaintenanceServiceDialogState extends State<MaintenanceServiceDialog>
    with VoiceDictation<MaintenanceServiceDialog> {
  final _name = TextEditingController();
  final _interval = TextEditingController(text: '3000');
  late final _lastKm = TextEditingController(text: '${widget.vehicle.km}');
  final _cost = TextEditingController();
  DateTime _serviceDate = DateTime.now();
  String? _formError;
  bool _isPeriodic = true;

  @override
  MaintenanceVoiceController get voiceController => widget.voiceController;

  @override
  String get idleButtonLabel => 'Dictar mantenimiento';

  @override
  void initState() {
    super.initState();
    voiceMessage = 'Dicta el trabajo realizado para rellenar el formulario.';
    startVoiceOnOpen(widget.startVoiceImmediately);
  }

  @override
  void dispose() {
    disposeVoice();
    _name.dispose();
    _interval.dispose();
    _lastKm.dispose();
    _cost.dispose();
    super.dispose();
  }

  @override
  ({bool ok, String message}) interpretTranscript(String words) {
    _formError = null;
    final draft = parseMaintenanceVoiceText(words);
    if (draft.description.isNotEmpty) _name.text = draft.description;
    if (draft.kilometers != null) _lastKm.text = '${draft.kilometers}';
    if (draft.cost != null) _cost.text = amountText(draft.cost!);
    _isPeriodic = draft.isPeriodic;
    if (draft.intervalSuggested != null) {
      _interval.text = '${draft.intervalSuggested}';
    } else if (!_isPeriodic) {
      _interval.text = '';
    } else if (_interval.text.trim().isEmpty) {
      _interval.text = '3000';
    }
    _serviceDate = draft.date;
    return draft.description.isEmpty
        ? (
            ok: false,
            message: 'No se identificó el trabajo realizado. Escríbelo antes de guardar.',
          )
        : (
            ok: true,
            message: 'Dictado interpretado. Revisa y corrige los campos antes de guardar.',
          );
  }

  void _save() {
    final name = _name.text.trim();
    final last = parseWholeNumber(_lastKm.text) ?? -1;
    if (name.isEmpty) {
      setState(
        () => _formError = 'Describe el trabajo realizado antes de guardar.',
      );
      return;
    }
    if (last < 0 || last > widget.vehicle.km) {
      setState(
        () => _formError =
            'El kilometraje no puede superar los ${widget.vehicle.km} km registrados en la moto.',
      );
      return;
    }
    var interval = 0;
    if (_isPeriodic) {
      interval = parseWholeNumber(_interval.text) ?? 0;
      if (interval <= 0) interval = 3000;
    }
    Navigator.of(context).pop(
      ServiceEntry(
        vehicleId: widget.vehicle.id,
        name: name,
        intervalKm: interval,
        lastKm: last,
        cost: parseAmount(_cost.text) ?? 0,
        date: dateIso(_serviceDate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassDialog(
    title: const Text('Registrar mantenimiento'),
    content: SizedBox(
      width: double.maxFinite,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          buildVoicePanel(),
          const SizedBox(height: 16),
          Glass(
            radius: 16,
            tint: AppColors.surface2,
            opacity: .45,
            borderAlpha: .10,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mantenimiento periódico',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Activa para definir un intervalo de km.',
                        style: TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _isPeriodic,
                  onChanged: (value) => setState(() {
                    _isPeriodic = value;
                    if (!value) {
                      _interval.text = '';
                    } else if (_interval.text.trim().isEmpty) {
                      _interval.text = '3000';
                    }
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Datos reconocidos (revisa y corrige)',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: .6,
            ),
          ),
          const SizedBox(height: 8),
          _PreviewField(_name, 'Trabajo realizado'),
          _PreviewField(_lastKm, 'Kilometraje del servicio', numeric: true),
          _PreviewField(_cost, 'Costo del servicio (opcional)', numeric: true),
          DateField(
            label: 'Fecha del mantenimiento',
            value: _serviceDate,
            onChanged: (d) => setState(() => _serviceDate = d),
          ),
          if (_isPeriodic)
            _PreviewField(
              _interval,
              'Intervalo de mantenimiento (km)',
              numeric: true,
            )
          else
            Glass(
              radius: 16,
              tint: AppColors.surface2,
              opacity: .35,
              borderAlpha: .08,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.event_repeat_rounded,
                    color: AppColors.muted,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Intervalo: No aplica / Eventual',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          if (_formError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                _formError!,
                style: TextStyle(color: AppColors.red, fontSize: 12),
              ),
            ),
        ],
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

class _PreviewField extends StatelessWidget {
  const _PreviewField(this.controller, this.label, {this.numeric = false});

  final TextEditingController controller;
  final String label;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    final subtle = AppColors.ink.withValues(alpha: .10);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.ink.withValues(alpha: .04),
          border: border(subtle),
          enabledBorder: border(subtle),
          focusedBorder: border(AppColors.accent, 1.1),
        ),
      ),
    );
  }
}
