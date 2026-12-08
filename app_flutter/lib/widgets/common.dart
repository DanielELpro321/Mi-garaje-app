import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/image_storage.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'glass.dart';

const tabular = [FontFeature.tabularFigures()];

/// Título grande estilo iOS con una línea pequeña encima.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, this.subtitle, {super.key, this.trailing});

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HudLabel(subtitle),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.1,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, right: 2),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 19,
              letterSpacing: -.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (action != null)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Text(
                action!,
                style: TextStyle(
                  color: AppColors.accentBright,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Etiqueta de estado: punto de color + texto, sobre vidrio teñido.
class Pill extends StatelessWidget {
  const Pill(this.text, this.color, {super.key, this.dot = true});

  final String text;
  final Color color;
  final bool dot;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      color: color.withValues(alpha: .12),
      border: Border.all(color: color.withValues(alpha: .22), width: .8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot) ...[StatusDot(color, size: 6), const SizedBox(width: 6)],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.isDark
                  ? Color.lerp(color, Colors.white, .25)
                  : color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      boxShadow: [
        BoxShadow(color: color.withValues(alpha: .7), blurRadius: size),
      ],
    ),
  );
}

/// Cuadro de ícono redondeado (como en Ajustes de iOS).
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 36});

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppColors.accent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: .30), color.withValues(alpha: .12)],
        ),
        border: Border.all(color: color.withValues(alpha: .28), width: .8),
      ),
      child: Icon(
        icon,
        size: size * .5,
        color: AppColors.isDark ? Color.lerp(color, Colors.white, .3) : color,
      ),
    );
  }
}

/// Botón circular de vidrio (acciones en encabezados).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 44,
    this.child,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final button = Pressable(
      onTap: onTap,
      scale: .9,
      child: Glass(
        radius: size / 2,
        child: SizedBox(
          width: size,
          height: size,
          child: child ?? Icon(icon, size: size * .46, color: AppColors.text),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: tooltip,
      child: tooltip == null
          ? button
          : Tooltip(message: tooltip!, child: button),
    );
  }
}

/// Anillo de progreso fino.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.color,
    this.size = 40,
    this.stroke = 3.5,
    this.child,
  });

  final double value;
  final Color color;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _RingPainter(value.clamp(0, 1), color, stroke),
      child: Center(child: child),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.stroke);

  final double value;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.ink.withValues(alpha: .08),
    );
    if (value <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color;
}

/// Lista agrupada de iOS: un solo vidrio con filas separadas por líneas.
class GroupedList extends StatelessWidget {
  const GroupedList({super.key, required this.children, this.indent = 66});

  final List<Widget> children;

  /// Sangría izquierda del separador.
  final double indent;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 26,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Padding(
              padding: EdgeInsets.only(left: indent),
              child: Container(height: .6, color: AppColors.line),
            ),
          children[i],
        ],
      ],
    ),
  );
}

/// Fila de una [GroupedList].
class GlassRow extends StatelessWidget {
  const GlassRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.subtitleColor,
    this.chevron = false,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? subtitleColor;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.text,
                    letterSpacing: -.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      color: subtitleColor ?? AppColors.muted,
                      fontFeatures: tabular,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          if (chevron) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.faint),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        highlightColor: AppColors.ink.withValues(alpha: .05),
        splashColor: Colors.transparent,
        child: row,
      ),
    );
  }
}

class EmptyCard extends StatelessWidget {
  const EmptyCard(this.text, {super.key, this.icon = Icons.blur_on_rounded});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 26,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
    child: Row(
      children: [
        Icon(icon, color: AppColors.faint, size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: AppColors.muted, fontSize: 14),
          ),
        ),
      ],
    ),
  );
}

/// Dato numérico en una tarjeta de vidrio.
class MetricTile extends StatelessWidget {
  const MetricTile(this.title, this.value, {super.key, this.icon, this.unit});

  final String title;
  final String value;
  final IconData? icon;
  final String? unit;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 22,
    padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: AppColors.accentBright),
          const SizedBox(height: 14),
        ],
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              text: value,
              children: [
                if (unit != null)
                  TextSpan(
                    text: ' $unit',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                  ),
              ],
            ),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -.6,
              color: AppColors.text,
              fontFeatures: tabular,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: AppColors.muted, fontSize: 11.5),
        ),
      ],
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

/// Fila para elegir una fecha.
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: AppColors.ink.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: value,
            firstDate: DateTime(2000),
            lastDate: DateTime(2200),
          );
          if (picked != null) onChanged(picked);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const IconBadge(Icons.calendar_today_rounded, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: AppColors.muted, fontSize: 14),
                ),
              ),
              Text(
                dateLabel(dateIso(value)),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontFeatures: tabular,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Muestra una imagen guardada (asset o archivo de la app) con respaldo.
class StoredImage extends StatelessWidget {
  const StoredImage(
    this.path, {
    super.key,
    this.fit = BoxFit.contain,
    this._fallback,
    this.cacheWidth,
  });

  final String? path;
  final BoxFit fit;
  final Widget? _fallback;

  Widget get fallback =>
      _fallback ??
      Icon(Icons.two_wheeler_rounded, size: 34, color: AppColors.faint);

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
    final initials = DecoratedBox(
      decoration: BoxDecoration(gradient: AppColors.accentGradient),
      child: Center(
        child: Text(
          initialsOf(name),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: fontSize,
            color: Colors.white,
            letterSpacing: .5,
          ),
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: .5),
            Colors.white.withValues(alpha: .05),
            Colors.white.withValues(alpha: .25),
          ],
        ),
      ),
      child: ClipOval(
        child: SizedBox.expand(
          child: StoredImage(
            path,
            fit: BoxFit.cover,
            cacheWidth: 300,
            fallback: initials,
          ),
        ),
      ),
    );
  }
}

/// Etiqueta técnica estilo HUD: mayúsculas, monoespaciada, con una marca
/// de acento.
class HudLabel extends StatelessWidget {
  const HudLabel(this.text, {super.key, this.size = 11, this.color});

  final String text;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 3,
        height: size * .9,
        decoration: BoxDecoration(
          color: color ?? AppColors.accent,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 7),
      Flexible(
        child: Text(
          text.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.muted,
            fontSize: size,
            letterSpacing: size * .18,
            fontWeight: FontWeight.w600,
            fontFamily: AppColors.monoFamily,
            fontFamilyFallback: AppColors.mono,
          ),
        ),
      ),
    ],
  );
}
