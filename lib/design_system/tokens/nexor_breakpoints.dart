/// Responsive layout breakpoints aligned with Material 3 window size classes.
abstract final class NexorBreakpoints {
  /// Widths below this value are treated as compact and use bottom navigation.
  static const double compactMaxWidth = 600;

  static bool isCompact(double width) => width < compactMaxWidth;
}
