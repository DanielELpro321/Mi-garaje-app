import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/image_picking.dart';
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
                color: AppColors.red,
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
  });

  final AppActions actions;
  final List<String> picks;

  /// Nombre fijo (SOAT, Tecnomecánica). Si es `null` se puede escribir.
  final String? kind;
  final VehicleDocument? existing;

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
        const SizedBox(height: 12),
        ImagePickerRow(
          path: _imagePath,
          busy: _busy,
          title: 'Foto del documento',
          emptyHint: 'Opcional. Galería, cámara o archivos.',
          onPick: _pick,
          onClear: () => setState(() => _imagePath = null),
        ),
      ],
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
