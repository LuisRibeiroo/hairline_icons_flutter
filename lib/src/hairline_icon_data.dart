import 'hairline_glyph.dart';

/// Outline or solid drawing of a Hairline icon.
enum HairlineIconVariant {
  /// Stroked drawing (the default).
  outline,

  /// Filled drawing. Icons without a distinct solid drawing use the outline.
  solid,
}

/// One Hairline icon, drawn on a 20 px grid and refitted to a 16 px grid.
///
/// Use the generated constants in `HairlineIcons`; render with `HairlineIcon`.
/// When [solid20] and [solid16] are null the icon has no distinct solid drawing,
/// so the solid variant and the active state reuse the outline.
final class HairlineIconData {
  /// Creates icon data. Normally only the generated `HairlineIcons` does this.
  const HairlineIconData({
    required this.name,
    required this.outline20,
    required this.outline16,
    this.solid20,
    this.solid16,
  }) : assert(
         (solid20 == null) == (solid16 == null),
         'solid20 and solid16 must both be set or both be null',
       );

  /// Upstream kebab-case name (`circle-check`).
  final String name;

  /// Outline drawing on the 20 px grid, used above 17 px.
  final HairlineGlyph outline20;

  /// Outline drawing on the 16 px grid, used at 17 px and below.
  final HairlineGlyph outline16;

  /// Solid drawing on the 20 px grid, or null when the icon has none.
  final HairlineGlyph? solid20;

  /// Solid drawing on the 16 px grid, or null when the icon has none.
  final HairlineGlyph? solid16;

  /// Whether the icon has a solid drawing different from its outline.
  bool get hasDistinctSolid => solid20 != null;

  /// Drawing for [variant] on the grid chosen for the rendered size.
  HairlineGlyph glyph({
    required HairlineIconVariant variant,
    required bool smallGrid,
  }) {
    final outline = smallGrid ? outline16 : outline20;
    if (variant == HairlineIconVariant.outline) return outline;
    return (smallGrid ? solid16 : solid20) ?? outline;
  }

  @override
  String toString() => 'HairlineIconData($name)';
}
