import 'package:flutter/material.dart';

import 'finanzas_palette.dart';

class AuroraBackground extends StatelessWidget {
  const AuroraBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: FinanzasPalette.backgroundGradient,
      ),
      child: child,
    );
  }
}
