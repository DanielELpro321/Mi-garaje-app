import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'common.dart';
import 'glass.dart';

/// Fila con vista previa para adjuntar una imagen en un formulario.
class ImagePickerRow extends StatelessWidget {
  const ImagePickerRow({
    super.key,
    required this.path,
    required this.title,
    required this.emptyHint,
    required this.onPick,
    required this.onClear,
    this.busy = false,
    this.busyText,
  });

  final String? path;
  final String title;
  final String emptyHint;
  final VoidCallback onPick;
  final VoidCallback onClear;
  final bool busy;
  final String? busyText;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 14,
    tint: AppColors.surface2,
    opacity: .4,
    borderAlpha: .1,
    padding: const EdgeInsets.all(10),
    child: Row(
      children: [
        Container(
          width: 56,
          height: 56,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: AppColors.surface,
          ),
          child: busy
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : StoredImage(
                  path,
                  fit: BoxFit.cover,
                  cacheWidth: 200,
                  fallback: const Icon(
                    Icons.image_outlined,
                    color: AppColors.muted,
                  ),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                busy
                    ? busyText ?? 'Procesando imagen...'
                    : path == null
                    ? emptyHint
                    : 'Imagen seleccionada',
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Elegir imagen',
          onPressed: busy ? null : onPick,
          icon: const Icon(Icons.upload_file_rounded, color: AppColors.accentBright),
        ),
        if (path != null && !busy)
          IconButton(
            tooltip: 'Quitar imagen',
            onPressed: onClear,
            icon: const Icon(Icons.close_rounded, color: AppColors.muted),
          ),
      ],
    ),
  );
}
