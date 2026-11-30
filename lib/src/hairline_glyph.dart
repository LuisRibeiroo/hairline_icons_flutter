/// Drawing model for one Hairline icon variant on one grid.
///
/// Paths are normalised by `tool/generate.mjs` to absolute
/// `M`/`L`/`C`/`Q`/`Z` commands in grid units (0–16 or 0–20).
final class HairlineGlyph {
  /// Creates a glyph from its top-level [nodes].
  const HairlineGlyph(this.nodes);

  /// Painted in order, like the children of the source `<svg>`.
  final List<HairlineNode> nodes;
}

/// A top-level element of a glyph.
sealed class HairlineNode {
  const HairlineNode();
}

/// A path painted in the icon colour.
///
/// Strokes use the size-dependent stroke width with round caps and joins.
final class HairlineShape extends HairlineNode {
  /// A path drawn as a stroke only.
  const HairlineShape.stroke(this.path) : fill = false, stroke = true;

  /// A path drawn as a fill only.
  const HairlineShape.fill(this.path) : fill = true, stroke = false;

  /// A path filled and then stroked (solid drawings).
  const HairlineShape.fillStroke(this.path) : fill = true, stroke = true;

  /// Normalised path data in grid units.
  final String path;

  /// Whether the path is filled.
  final bool fill;

  /// Whether the path is stroked with the size-dependent stroke width.
  final bool stroke;
}

/// Shapes painted through a black/white mask, used to cut gaps where
/// strokes overlap or to punch details out of solid fills.
final class HairlineMaskGroup extends HairlineNode {
  /// Creates a group painting [children] through [mask].
  const HairlineMaskGroup(this.children, this.mask);

  /// Shapes painted in the icon colour, then masked.
  final List<HairlineShape> children;

  /// Applied in order on a transparent mask: [HairlineMaskShape.reveal]
  /// shows content, [HairlineMaskShape.cut] hides it.
  final List<HairlineMaskShape> mask;
}

/// One shape of a [HairlineMaskGroup] mask. Mask strokes keep their own
/// fixed width in grid units.
final class HairlineMaskShape {
  /// A mask shape that shows the group's content where it paints.
  const HairlineMaskShape.reveal(
    this.path, {
    this.fill = false,
    this.strokeWidth,
    this.roundCap = true,
  }) : reveal = true;

  /// A mask shape that hides the group's content where it paints.
  const HairlineMaskShape.cut(
    this.path, {
    this.fill = false,
    this.strokeWidth,
    this.roundCap = true,
  }) : reveal = false;

  /// Normalised path data in grid units.
  final String path;

  /// True for [HairlineMaskShape.reveal], false for [HairlineMaskShape.cut].
  final bool reveal;

  /// Whether the path's interior is part of the mask.
  final bool fill;

  /// Stroke width in grid units, or null when the path is not stroked.
  final double? strokeWidth;

  /// Round stroke caps when true, butt caps otherwise.
  final bool roundCap;
}
