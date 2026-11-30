import 'dart:math' as math;

/// Optical sizing rules from Hairline Icons (`iconStroke` upstream).
///
/// At 17 px and below the 16 px drawing is used with a 1.5 stroke; above that
/// the 20 px drawing with 1.75, thinning gradually past 20 px so large icons
/// do not look heavy. Stroke widths are in grid units.
abstract final class HairlineMetrics {
  /// Grid of the small drawing, in px.
  static const double smallGrid = 16;

  /// Grid of the large drawing, in px.
  static const double largeGrid = 20;

  /// Largest rendered size that uses the small drawing.
  static const double smallGridMaxSize = 17;

  /// Stroke width of the small drawing, in grid units.
  static const double smallStroke = 1.5;

  /// Stroke width of the large drawing at 20 px, in grid units.
  static const double largeStroke = 1.75;

  /// Whether an icon rendered at [size] uses the 16 px drawing.
  static bool usesSmallGrid(double size) => size <= smallGridMaxSize;

  /// Grid size of the drawing used at [size].
  static double gridFor(double size) =>
      usesSmallGrid(size) ? smallGrid : largeGrid;

  /// Stroke width, in grid units, for an icon rendered at [size].
  ///
  /// Throws an [ArgumentError] unless [size] is finite and positive.
  static double strokeWidthFor(double size) {
    _checkSize(size);
    if (usesSmallGrid(size)) return smallStroke;
    if (size <= largeGrid) return largeStroke;
    return largeStroke * math.pow(size / largeGrid, -0.4).toDouble();
  }

  static void _checkSize(double size) {
    if (!size.isFinite || size <= 0) {
      throw ArgumentError.value(
        size,
        'size',
        'must be a finite positive number',
      );
    }
  }
}
