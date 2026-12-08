import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Superficie "Liquid Glass": desenfoca lo que hay detrás, lo tiñe muy poco
/// y dibuja un borde especular (más brillante arriba a la izquierda, como
/// el vidrio de iOS 26).
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 26,
    this.blur = 22,
    this.tint,
    this.opacity = .055,
    this.padding = EdgeInsets.zero,
    this.borderAlpha = .16,
    this.highlight = .06,
    this.shadow = false,
    this.glow,
    this.rimColor,
  });

  final Widget child;
  final double radius;
  final double blur;

  /// Color del vidrio; si es nulo usa el relleno neutro del tema.
  final Color? tint;
  final double opacity;
  final EdgeInsetsGeometry padding;

  /// Intensidad del borde de luz.
  final double borderAlpha;

  /// Brillo del degradado interior (arriba).
  final double highlight;
  final bool shadow;

  /// Halo de color suave alrededor (estado o acento).
  final Color? glow;

  /// Color del borde especular; blanco si es nulo.
  final Color? rimColor;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final dark = AppColors.isDark;
    final tint = this.tint;
    final base = tint == null
        ? AppColors.glassFill
        : tint.withValues(
            alpha: dark ? opacity : (opacity * 1.6).clamp(0, .92),
          );

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(
              Colors.white.withValues(alpha: dark ? highlight * .6 : .25),
              base,
            ),
            base.withValues(alpha: base.a * (dark ? .75 : .9)),
          ],
        ),
        border: dark
            ? null
            : Border.all(color: Colors.black.withValues(alpha: .05), width: .6),
      ),
      child: CustomPaint(
        foregroundPainter: _RimPainter(
          radius: radius,
          alpha: borderAlpha,
          color: rimColor ?? Colors.white,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );

    if (blur > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: surface,
      );
    }
    surface = ClipRRect(borderRadius: borderRadius, child: surface);

    if (!shadow && glow == null && dark) return surface;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          if (!dark)
            BoxShadow(
              color: const Color(0xFF1B2340)
                  .withValues(alpha: shadow ? .10 : .06),
              blurRadius: shadow ? 34 : 22,
              offset: Offset(0, shadow ? 14 : 8),
              spreadRadius: -8,
            ),
          if (shadow && dark)
            BoxShadow(
              color: Colors.black.withValues(alpha: .45),
              blurRadius: 40,
              offset: const Offset(0, 18),
              spreadRadius: -12,
            ),
          if (glow != null)
            BoxShadow(
              color: glow!.withValues(alpha: .28),
              blurRadius: 36,
              offset: const Offset(0, 12),
              spreadRadius: -14,
            ),
        ],
      ),
      child: surface,
    );
  }
}

/// Borde de 1 px con degradado: luz fuerte arriba-izquierda, casi nada en
/// el centro y un reflejo suave abajo-derecha.
class _RimPainter extends CustomPainter {
  _RimPainter({required this.radius, required this.alpha, required this.color});

  final double radius;
  final double alpha;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (alpha <= 0) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(.5),
      Radius.circular(radius - .5),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: (alpha * 3).clamp(0, 1)),
          color.withValues(alpha: alpha * .35),
          color.withValues(alpha: alpha * .2),
          color.withValues(alpha: alpha * 1.4),
        ],
        stops: const [0, .35, .65, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.radius != radius || old.alpha != alpha || old.color != color;
}

/// Tarjeta de vidrio estándar de la app.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.onTap,
    this.glow,
    this.rimColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? glow;
  final Color? rimColor;

  @override
  Widget build(BuildContext context) {
    final glass = Glass(
      radius: radius,
      padding: padding,
      glow: glow,
      rimColor: rimColor,
      child: child,
    );
    if (onTap == null) return glass;
    return Pressable(onTap: onTap!, child: glass);
  }
}

/// Encoge un poco el hijo al presionarlo (respuesta táctil de iOS).
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = .97,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback onTap;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _set(true),
    onTapCancel: () => _set(false),
    onTapUp: (_) => _set(false),
    onTap: () {
      if (widget.haptic) HapticFeedback.lightImpact();
      widget.onTap();
    },
    child: AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _down ? .85 : 1,
        duration: const Duration(milliseconds: 160),
        child: widget.child,
      ),
    ),
  );
}

class GlassDialog extends StatelessWidget {
  const GlassDialog({super.key, this.title, this.content, this.actions});

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * .8;
    final buttons = actions;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      child: SizedBox(
        width: double.maxFinite,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight),
          child: Glass(
            radius: 34,
            blur: 40,
            tint: AppColors.glassDark,
            opacity: .74,
            highlight: .08,
            borderAlpha: .2,
            shadow: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null)
                    DefaultTextStyle(
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.5,
                      ),
                      child: title!,
                    ),
                  if (title != null) const SizedBox(height: 18),
                  if (content != null)
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: content!,
                      ),
                    ),
                  if (buttons != null && buttons.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: buttons,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fondo de la app: color sólido (negro puro en oscuro, gris perla en
/// claro).
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key});

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: ColoredBox(color: AppColors.background));
}
