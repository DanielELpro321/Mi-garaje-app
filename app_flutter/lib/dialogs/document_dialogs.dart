import 'package:flutter/material.dart';

import '../models/models.dart';
import '../data/image_storage.dart';
import '../services/document_parser.dart';
import '../services/image_picking.dart';
import '../services/text_recognition.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/image_picker_row.dart';

class DocumentFormResult {
  const DocumentFormResult({
    required this.name,
    required this.expiry,
    required this.details,
    required this.imagePath,
  });

  final String name;
  final DateTime expiry;
  final String details;
  final String? imagePath;
}

Color documentStatusColor(DocumentStatus status) => switch (status) {
  DocumentStatus.expired || DocumentStatus.expiresToday => AppColors.red,
  DocumentStatus.expiringSoon => AppColors.orange,
  DocumentStatus.valid => AppColors.green,
};

extension DocumentFlows on AppActions {
  /// Botón "Subir SOAT" / "Ver SOAT" de Inicio.
  Future<void> openDocument(String kind) async {
    final vehicle = controller.vehicle;
    if (vehicle == null) {
      message('Agrega primero una moto.', isError: true);
      return;
    }
    final existing = controller.documentOf(vehicle, kind);
    if (existing != null) {
      await viewDocument(existing);
    } else {
      await editDocument(kind: kind);
    }
  }

  /// Crea o actualiza un documento. Sin [kind] se pide el nombre.
  Future<void> editDocument({String? kind, VehicleDocument? existing}) async {
    final vehicle = controller.vehicle;
    if (vehicle == null) {
      message('Agrega primero una moto.', isError: true);
      return;
    }
    final picks = <String>[];
    final result = await showGlassDialog<DocumentFormResult>(
      builder: (_) => DocumentFormDialog(
        actions: this,
        picks: picks,
        kind: kind ?? existing?.name,
        existing: existing,
        vehiclePlate: vehicle.plate,
      ),
    );
    if (result != null) {
      await run(
        () => controller.saveDocument(
          VehicleDocument(
            id: existing?.id,
            vehicleId: vehicle.id,
            name: result.name,
            expiry: dateIso(result.expiry),
            details: result.details,
            imagePath: result.imagePath,
          ),
        ),
        success: '${result.name} guardado',
      );
    }
    for (final p in picks) {
      if (p != result?.imagePath) await controller.discardImageIfUnused(p);
    }
  }

  Future<void> viewDocument(VehicleDocument doc) async {
    final status = doc.status();
    final color = documentStatusColor(status);
    final update = await showGlassDialog<bool>(
      builder: (context) => GlassDialog(
        title: Text(doc.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.calendar_month_rounded,
                color: AppColors.accentBright,
              ),
              title: const Text('Fecha de vencimiento'),
              subtitle: Text(longDateLabel(doc.expiry)),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Pill(doc.statusLabel(), color),
            ),
            if (doc.details.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(doc.details, style: const TextStyle(fontSize: 13)),
            ],
            if (doc.imagePath != null) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => viewImage(doc.imagePath!),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Ver foto'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Actualizar'),
          ),
        ],
      ),
    );
    if (update == true) await editDocument(existing: doc);
  }

  Future<void> deleteDocument(VehicleDocument doc) async {
    final ok = await confirm(
      '¿Eliminar ${doc.name}?',
      'Se borrarán la fecha, los detalles y la foto guardada.',
    );
    if (!ok) return;
    await run(() => controller.deleteDocument(doc));
  }
}

class DocumentFormDialog extends StatefulWidget {
  const DocumentFormDialog({
    super.key,
    required this.actions,
    required this.picks,
    this.kind,
    this.existing,
    this.vehiclePlate = '',
  });

  final AppActions actions;
  final List<String> picks;

  /// Nombre fijo (SOAT, Tecnomecánica). Si es `null` se puede escribir.
  final String? kind;
  final VehicleDocument? existing;

  /// Placa de la moto, para avisar si la del documento no coincide.
  final String vehiclePlate;

  @override
  State<DocumentFormDialog> createState() => _DocumentFormDialogState();
}

class _DocumentFormDialogState extends State<DocumentFormDialog> {
  late final _name = TextEditingController(text: widget.kind ?? '');
  late final _details = TextEditingController(
    text: widget.existing?.details ?? '',
  );

  // La fecha vive en el estado del diálogo: antes se declaraba dentro del
  // builder y se reiniciaba en cada redibujado, así que nunca se guardaba.
  late DateTime _expiry =
      DateTime.tryParse(widget.existing?.expiry ?? '') ??
      DateTime.now().add(const Duration(days: 365));
  late String? _imagePath = widget.existing?.imagePath;
  bool _busy = false;
  bool _reading = false;

  /// Resultado de leer la foto, para mostrarlo bajo la imagen.
  String? _scanNote;
  bool _scanOk = false;

  /// Último texto de detalles puesto automáticamente (para no pisar lo que
  /// el usuario escribió a mano).
  String? _autoDetails;

  @override
  void dispose() {
    _name.dispose();
    _details.dispose();
    super.dispose();
  }

  String get _title {
    if (widget.existing != null) return 'Actualizar ${widget.existing!.name}';
    if (widget.kind != null) return 'Subir ${widget.kind}';
    return 'Agregar documento';
  }

  Future<void> _pick() async {
    setState(() => _busy = true);
    final path = await widget.actions.pickImage(ImagePurpose.document);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (path != null) {
        widget.picks.add(path);
        _imagePath = path;
      }
    });
    if (path != null) await _readPhoto(path);
  }

  /// Lee la foto y rellena la fecha de vencimiento y los detalles.
  Future<void> _readPhoto(String stored) async {
    final file = ImageStorage.fileFor(stored);
    if (file == null) return;
    setState(() {
      _reading = true;
      _scanNote = null;
    });
    final text = await TextRecognition.recognize(file.path);
    if (!mounted) return;
    final scan = text == null ? null : parseDocumentText(text);
    setState(() {
      _reading = false;
      if (scan == null) {
        _scanOk = false;
        _scanNote = 'No se pudo leer la foto. Ingresa la fecha de vencimiento manualmente.';
        return;
      }
      if (scan.expiry != null) _expiry = scan.expiry!;
      final current = _details.text.trim();
      if (scan.details.isNotEmpty &&
          (current.isEmpty || current == _autoDetails)) {
        _details.text = scan.details;
        _autoDetails = scan.details;
      }
      final notes = <String>[
        scan.expiry != null
            ? 'Fecha leída de la foto: ${dateLabel(dateIso(scan.expiry!))}. Revísala antes de guardar.'
            : 'No se encontró la fecha de vencimiento en la foto. Ingrésala manualmente.',
        if (scan.plate != null &&
            widget.vehiclePlate.isNotEmpty &&
            !samePlate(scan.plate!, widget.vehiclePlate))
          'Ojo: la placa del documento (${scan.plate}) no coincide con la de tu moto (${widget.vehiclePlate}).',
      ];
      _scanOk = scan.expiry != null && notes.length == 1;
      _scanNote = notes.join('\n');
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      widget.actions.message('Escribe el nombre del documento.', isError: true);
      return;
    }
    Navigator.pop(
      context,
      DocumentFormResult(
        name: name,
        expiry: _expiry,
        details: _details.text.trim(),
        imagePath: _imagePath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassDialog(
    title: Text(_title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.kind == null)
          AppTextField(_name, 'Nombre (SOAT, tecnomecánica...)'),
        ImagePickerRow(
          path: _imagePath,
          busy: _busy || _reading,
          busyText: _reading ? 'Leyendo el documento...' : null,
          title: 'Foto del documento',
          emptyHint: 'Tómale foto y se leen la fecha y los datos.',
          onPick: _pick,
          onClear: () => setState(() {
            _imagePath = null;
            _scanNote = null;
          }),
        ),
        if (_scanNote != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _scanNote!,
              style: TextStyle(
                color: _scanOk ? AppColors.green : AppColors.orange,
                fontSize: 12,
              ),
            ),
          ),
        const SizedBox(height: 4),
        DateField(
          key: const ValueKey('document-expiry'),
          label: 'Fecha de vencimiento',
          value: _expiry,
          onChanged: (d) => setState(() => _expiry = d),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('document-details'),
          controller: _details,
          maxLines: 4,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Detalles (opcional)',
            hintText: 'Aseguradora, número de póliza, CDA...',
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _busy || _reading ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _busy || _reading ? null : _save,
        child: const Text('Guardar'),
      ),
    ],
  );
}
