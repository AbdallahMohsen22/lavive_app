import 'package:flutter/material.dart';

class Responsive {
  static bool isPhone(BuildContext context) =>
      MediaQuery.of(context).size.shortestSide < 600;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.shortestSide >= 600;

  /// Returns a value based on the device type.
  static double adaptiveValue(BuildContext context,
      {required double phone, required double tablet}) {
    return isTablet(context) ? tablet : phone;
  }

  /// Returns a font size that respects tablet vs phone but doesn't grow excessively.
  static double fontSize(BuildContext context, double baseFontSize) {
    if (isTablet(context)) {
      return baseFontSize * 1.5; // Scale up for tablets but cap it
    }
    return baseFontSize;
  }
}
