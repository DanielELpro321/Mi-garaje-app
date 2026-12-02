import 'package:flutter/material.dart';

import '../data/image_storage.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'glass.dart';

class PageHeader extends StatelessWidget {
  const PageHeader(this.title, this.subtitle, {super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 28,
          height: 1.29,
          fontWeight: FontWeight.w400,
          color: AppColors.text,
        ),
      ),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: AppColors.muted)),
    ],
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      if (action != null)
        TextButton(
          onPressed: onAction,
          child: Text(action!, style: const TextStyle(color: AppColors.red)),
        ),
    ],
  );
}

class Pill extends StatelessWidget {
  const Pill(this.text, this.color, {super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.withValues(alpha: .22), color.withValues(alpha: .07)],
      ),
      border: Border.all(color: color.withValues(alpha: .32)),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: .16),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class EmptyCard extends StatelessWidget {
  const EmptyCard(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Panel(
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: AppColors.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: const TextStyle(color: AppColors.muted)),
        ),
      ],
    ),
  );
}

class MetricTile extends StatelessWidget {
  const MetricTile(this.title, this.value, {super.key});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 78,
    child: Glass(
      radius: 16,
      tint: AppColors.surface,
      opacity: .56,
      borderAlpha: .13,
      highlight: .09,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 10),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );
}

class AppTextField extends StatelessWidget {
  const AppTextField(
    this.controller,
    this.label, {
    super.key,
    this.numeric = false,
    this.required = false,
    this.capitalization = TextCapitalization.sentences,
  });

  final TextEditingController controller;
  final String label;
  final bool numeric;
  final bool required;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      textCapitalization: capitalization,
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (value) => value == null || value.trim().isEmpty
                ? 'Este campo es obligatorio'
                : null
          : null,
    ),
  );
}

/// Fila para elegir una fecha. Reemplaza el `ListTile` + `showDatePicker`
/// que estaba repetido en cada formulario.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.calendar_month_rounded, color: AppColors.red),
    title: Text(label),
    subtitle: Text(dateLabel(dateIso(value))),
    onTap: () async {
      final picked = await showDatePicker(
        context: context,
        initialDate: value,
        firstDate: DateTime(2000),
        lastDate: DateTime(2200),
      );
      if (picked != null) onChanged(picked);
    },
  );
}

/// Muestra una imagen guardada (asset o archivo de la app) con respaldo.
class StoredImage extends StatelessWidget {
  const StoredImage(
    this.path, {
    super.key,
    this.fit = BoxFit.contain,
    this.fallback = const Icon(
      Icons.two_wheeler_rounded,
      size: 34,
      color: AppColors.muted,
    ),
    this.cacheWidth,
  });

  final String? path;
  final BoxFit fit;
  final Widget fallback;

  /// Decodifica la imagen a este ancho para ahorrar memoria.
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final p = path;
    if (p == null || p.isEmpty) return fallback;
    if (ImageStorage.isAsset(p)) {
      return Image.asset(p, fit: fit, errorBuilder: (_, _, _) => fallback);
    }
    final file = ImageStorage.fileFor(p);
    if (file == null) return fallback;
    return Image.file(
      file,
      fit: fit,
      cacheWidth: cacheWidth,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class AvatarCircle extends StatelessWidget {
  const AvatarCircle({
    super.key,
    required this.path,
    required this.name,
    this.size = 58,
    this.fontSize = 14,
  });

  final String? path;
  final String name;
  final double size;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final initials = Center(
      child: Text(
        initialsOf(name),
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: fontSize),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface2,
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
      ),
      child: ClipOval(
        child: StoredImage(
          path,
          fit: BoxFit.cover,
          cacheWidth: 300,
          fallback: initials,
        ),
      ),
    );
  }
}
