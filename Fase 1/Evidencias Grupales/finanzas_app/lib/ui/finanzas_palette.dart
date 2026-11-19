import 'package:flutter/material.dart';

abstract final class FinanzasPalette {
  static const background = Color(0xFF050709);
  static const backgroundElevated = Color(0xFF0B1218);
  static const surface = Color(0xD916222B);
  static const surfaceStrong = Color(0xE01A2832);
  static const cyan = Color(0xFF00FFFF);
  static const cyanSoft = Color(0xFF78F8F2);
  static const violet = Color(0xFF9B59B6);
  static const violetSoft = Color(0xFFC09BFF);
  static const income = Color(0xFF48E7A3);
  static const expense = Color(0xFFFF817B);
  static const text = Color(0xFFF7FFFF);
  static const textMuted = Color(0xFF9AAEB6);
  static const divider = Color(0x334FD7D2);
  static const glassBorder = Color(0x4DADFFF9);
  static const topHighlight = Color(0x1FFFFFFF);

  static const backgroundGradient = RadialGradient(
    center: Alignment(0, -0.75),
    radius: 1.35,
    colors: [Color(0xFF142833), background, Color(0xFF010203)],
    stops: [0, .52, 1],
  );

  static const actionGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cyan, violet],
  );
}
