import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/backup.dart';
import '../services/error_log.dart';
import '../services/image_picking.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

extension ProfileFlows on AppActions {
  Future<void> editProfile() async {
    final picks = <String>[];
    final result = await showGlassDialog<_ProfileResult>(
      builder: (_) => _ProfileFormDialog(actions: this, picks: picks),
    );
    if (result != null) {
      await run(
        () => controller.updateProfile(
          owner: result.owner,
          nickname: result.nickname,
          city: result.city,
          avatarPath: result.avatarPath,
        ),
        success: 'Perfil actualizado',
      );
    }
    for (final p in picks) {
      if (p != result?.avatarPath) await controller.discardImageIfUnused(p);
    }
  }

  Future<void> editPrice() async {
    final form = GlobalKey<FormState>();
    final price = TextEditingController(
      text: controller.data.pricePerGallon.round().toString(),
    );
    final value = await showGlassDialog<double>(
      builder: (context) => GlassDialog(
        title: const Text('Precio del galón'),
        content: Form(
          key: form,
          child: AppTextField(
            price,
            'Precio en COP',
            numeric: true,
            required: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = parseAmount(price.text) ?? 0;
              if (!form.currentState!.validate() || parsed <= 0) return;
              Navigator.pop(context, parsed);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    price.dispose();
    if (value != null) await run(() => controller.setPricePerGallon(value));
  }

  Future<void> exportBackup() async {
    await run(() async {
      final bytes = await GarageBackup.export(controller.data);
      final uri = await FilePicker.saveFile(
        fileName: GarageBackup.fileName(DateTime.now()),
        bytes: bytes,
        mimeType: 'application/json',
        dialogTitle: 'Guardar respaldo de Mi Garaje',
      );
      if (uri != null) message('Respaldo guardado');
    }, errorPrefix: 'No se pudo crear el respaldo');
  }

  Future<void> importBackup() async {
    final ok = await confirm(
      '¿Restaurar un respaldo?',
      'Se reemplazarán todos los datos actuales (motos, registros y perfil) por los del archivo.',
      confirmLabel: 'Elegir archivo',
    );
    if (!ok) return;
    await run(() async {
      final file = await FilePicker.pickFile(type: FileType.any);
      final path = file?.path;
      if (path == null) return;
      final previousImages = controller.data.imagePaths.toList();
      final data = await GarageBackup.import(await GarageBackup.readFile(path));
      await controller.replaceAll(data);
      for (final image in previousImages) {
        await controller.discardImageIfUnused(image);
      }
      message('Respaldo restaurado');
    }, errorPrefix: 'No se pudo restaurar');
  }

  Future<void> showErrorLog() async {
    final log = await ErrorLog.read();
    final clear = await showGlassDialog<bool>(
      builder: (context) => GlassDialog(
        title: const Text('Registro de errores'),
        content: log.isEmpty
            ? const Text(
                'No hay errores registrados.',
                style: TextStyle(color: AppColors.muted),
              )
            : SelectableText(
                log,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  color: AppColors.muted,
                ),
              ),
        actions: [
          if (log.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Borrar'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
    if (clear == true) {
      await ErrorLog.clear();
      message('Registro borrado');
    }
  }
}

class _ProfileResult {
  const _ProfileResult(this.owner, this.nickname, this.city, this.avatarPath);

  final String owner;
  final String nickname;
  final String city;
  final String? avatarPath;
}

class _ProfileFormDialog extends StatefulWidget {
  const _ProfileFormDialog({required this.actions, required this.picks});

  final AppActions actions;
  final List<String> picks;

  @override
  State<_ProfileFormDialog> createState() => _ProfileFormDialogState();
}

class _ProfileFormDialogState extends State<_ProfileFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _data = widget.actions.controller.data;
  late final _name = TextEditingController(text: _data.owner);
  late final _nickname = TextEditingController(text: _data.nickname);
  late final _city = TextEditingController(text: _data.city);
  late String? _avatarPath = _data.avatarPath;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _nickname.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _busy = true);
    // La foto de perfil no pasa por el recorte de fondo de la moto.
    final path = await widget.actions.pickImage(ImagePurpose.avatar);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (path != null) {
        widget.picks.add(path);
        _avatarPath = path;
      }
    });
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      _ProfileResult(
        _name.text.trim(),
        _nickname.text.trim(),
        _city.text.trim(),
        _avatarPath,
      ),
    );
  }

  Widget _roundButton({
    required Color color,
    required IconData icon,
    required double size,
    required double padding,
    required VoidCallback? onTap,
    Color iconColor = Colors.white,
  }) => Material(
    color: color,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Icon(icon, size: size, color: iconColor),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassDialog(
    title: const Text('Editar perfil'),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                _busy
                    ? const SizedBox(
                        width: 96,
                        height: 96,
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : AvatarCircle(
                        path: _avatarPath,
                        name: _name.text.isEmpty ? _data.owner : _name.text,
                        size: 96,
                        fontSize: 26,
                      ),
                _roundButton(
                  color: AppColors.accent,
                  icon: Icons.camera_alt_rounded,
                  size: 18,
                  padding: 8,
                  onTap: _busy ? null : _pick,
                ),
                if (_avatarPath != null && !_busy)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: _roundButton(
                      color: AppColors.surface2,
                      icon: Icons.close_rounded,
                      size: 14,
                      padding: 4,
                      iconColor: AppColors.muted,
                      onTap: () => setState(() => _avatarPath = null),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppTextField(
            _name,
            'Tu nombre',
            required: true,
            capitalization: TextCapitalization.words,
          ),
          AppTextField(
            _nickname,
            'Apodo / usuario',
            capitalization: TextCapitalization.none,
          ),
          AppTextField(
            _city,
            'Ciudad',
            capitalization: TextCapitalization.words,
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
