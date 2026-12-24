import 'package:flutter/animation.dart';

/// Motion duration and easing tokens aligned with Material 3 Expressive.
abstract final class NexorMotion {
  static const Duration fast = Duration(milliseconds: 100);
  static const Duration medium = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);

  static const Curve standard = Curves.easeInOutCubicEmphasized;
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;
  static const Curve exit = Curves.easeInCubic;
}
