import 'package:flutter/material.dart';

/// Reusable sizes/paddings/fonts (no magic numbers)
class AppConst {
  AppConst._();

  // Fonts
  static const String fontPrimary = 'RAKAS';
  static const String fontSecondary = 'times';

  // Radii & spacing
  static const double brCard = 8;
  static const double brField = 24;
  static const double btnHeight = 44;

  // Layout
  static const EdgeInsets pagePadding = EdgeInsets.symmetric(horizontal: 20, vertical: 24);
  static const double maxFormWidth = 280;

  // Responsive clamps
  static double clampWidth(double screenW) => screenW < 420 ? screenW * 0.88 : 360;

  // Card height target (keyboard-safe)
  static double minScrollBodyHeight(double screenH) => screenH * 0.92;
}
