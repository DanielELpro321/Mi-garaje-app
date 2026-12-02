import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Superficie esmerilada inspirada en Liquid Glass de iOS 26: tinte
/// translúcido, desenfoque de fondo, borde de luz y brillo diagonal.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 24,
    this.blur = 0,
    this.tint = AppColors.surface,
    this.opacity = .58,
    this.padding = EdgeInsets.zero,
    this.borderAlpha = .14,
    this.highlight = .10,
    this.shadow = false,
    this.glow,
  });

  final Widget child;
  final double radius;
  final double blur;
  final Color tint;
  final double opacity;
  final EdgeInsetsGeometry padding;
  final double borderAlpha;
  final double highlight;
  final bool shadow;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final midTint = Color.lerp(tint, Colors.white, .03) ?? tint;

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: highlight),
            midTint.withValues(alpha: opacity),
            tint.withValues(alpha: opacity * .82),
          ],
          stops: const [0, .38, 1],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: borderAlpha),
          width: .8,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: borderRadius,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: .10),
                      Colors.transparent,
                      Colors.white.withValues(alpha: .025),
                    ],
                    stops: const [0, .45, 1],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: radius * .8,
            right: radius * .8,
            child: Container(
              height: .9,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.white.withValues(alpha: .45),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );

    if (blur > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: surface,
      );
    }
    surface = ClipRRect(borderRadius: borderRadius, child: surface);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          if (shadow)
            BoxShadow(
              color: Colors.black.withValues(alpha: .48),
              blurRadius: 28,
              offset: const Offset(0, 14),
              spreadRadius: -6,
            ),
          if (glow != null)
            BoxShadow(
              color: glow!.withValues(alpha: .20),
              blurRadius: 30,
              offset: const Offset(0, 10),
              spreadRadius: -10,
            ),
        ],
      ),
      child: surface,
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(15),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 22,
    tint: AppColors.surface,
    opacity: .56,
    borderAlpha: .13,
    highlight: .09,
    padding: padding,
    child: child,
  );
}

class GlassDialog extends StatelessWidget {
  const GlassDialog({super.key, this.title, this.content, this.actions});

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * .78;
    final buttons = actions;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: SizedBox(
        width: double.maxFinite,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight),
          child: Glass(
            radius: 30,
            blur: 32,
            tint: AppColors.glassDark,
            opacity: .78,
            borderAlpha: .20,
            highlight: .14,
            shadow: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null)
                    DefaultTextStyle(
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.3,
                      ),
                      child: title!,
                    ),
                  if (title != null) const SizedBox(height: 16),
                  if (content != null)
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: content!,
                      ),
                    ),
                  if (buttons != null && buttons.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 4,
                      runSpacing: 4,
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

class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C1016), Color(0xFF07090D), Color(0xFF05070A)],
          stops: [0, .42, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -190,
            right: -130,
            child: _Glow(
              color: AppColors.red.withValues(alpha: .30),
              size: 420,
            ),
          ),
          Positioned(
            top: 150,
            left: -190,
            child: _Glow(
              color: const Color(0xFF2F6BFF).withValues(alpha: .13),
              size: 380,
            ),
          ),
          Positioned(
            bottom: -180,
            right: -120,
            child: _Glow(
              color: const Color(0xFF8E2DE2).withValues(alpha: .10),
              size: 380,
            ),
          ),
          Positioned(
            bottom: 60,
            left: -120,
            child: _Glow(
              color: const Color(0xFF00C2A8).withValues(alpha: .07),
              size: 320,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
    ),
  );
}
