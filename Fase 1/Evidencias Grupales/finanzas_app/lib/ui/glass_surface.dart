import 'dart:ui';

import 'package:flutter/material.dart';

import 'finanzas_palette.dart';

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.radius = 22,
    this.color,
    this.borderColor,
    this.blurSigma = 10,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final double blurSigma;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? FinanzasPalette.glassBorder),
    );
    final content = Ink(
      decoration: ShapeDecoration(
        color: color ?? FinanzasPalette.surface,
        shape: shape,
        shadows: const [
          BoxShadow(
            color: Color(0xB0000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
          BoxShadow(
            color: FinanzasPalette.topHighlight,
            blurRadius: 1,
            offset: Offset(-1, -1),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Material(
            color: Colors.transparent,
            child: onTap == null
                ? content
                : InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(radius),
                    child: content,
                  ),
          ),
        ),
      ),
    );
  }
}
