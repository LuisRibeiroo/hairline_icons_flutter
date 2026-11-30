import 'package:flutter/widgets.dart';

import 'hairline_icon_data.dart';
import 'hairline_icon_painter.dart';
import 'hairline_icon_theme.dart';

/// Renders a [HairlineIconData] at any size and colour.
///
/// ```dart
/// HairlineIcon(HairlineIcons.bell)                                   // outline
/// HairlineIcon(HairlineIcons.bell, variant: HairlineIconVariant.solid)
/// HairlineIcon(HairlineIcons.bell, active: isSelected)               // outline ↔ solid crossfade
/// HairlineIcon(HairlineIcons.bell, size: 32, color: const Color(0xFFFF5A5F))
/// ```
///
/// - [variant] picks outline or solid (default from [HairlineIconTheme]).
/// - [active] overrides [variant] and crossfades outline → solid when it turns
///   true, using the upstream timings. Icons without a distinct solid drawing
///   stay outline.
/// - [animate] (default from [HairlineIconTheme]) turns the crossfade off;
///   the platform "reduce motion" setting always does.
/// - [size] and [color] default to the ambient [IconTheme], like [Icon]
///   (24 logical pixels without one). At 17 px and below the icon uses the
///   upstream 16 px drawing; above that the 20 px drawing, with the stroke
///   thinning gradually past 20 px.
/// - Without [semanticLabel] the icon is hidden from screen readers.
class HairlineIcon extends StatelessWidget {
  /// Creates a widget that draws [icon].
  const HairlineIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.variant,
    this.active,
    this.animate,
    this.semanticLabel,
  });

  /// The icon to draw, usually a `HairlineIcons` constant.
  final HairlineIconData icon;

  /// Width and height in logical pixels. Defaults to the ambient [IconTheme] size.
  final double? size;

  /// Icon colour. Defaults to the ambient [IconTheme] colour and opacity.
  final Color? color;

  /// Outline or solid drawing when [active] is null. Defaults to [HairlineIconTheme.variant].
  final HairlineIconVariant? variant;

  /// When set, draws solid if true and outline if false, crossfading on change.
  final bool? active;

  /// Whether [active] changes crossfade. Defaults to [HairlineIconTheme.animate].
  final bool? animate;

  /// Label announced by screen readers. Without one the icon is excluded from semantics.
  final String? semanticLabel;

  /// Size used when neither [size] nor an ambient [IconTheme] sets one.
  static const double defaultSize = 24;

  /// Solid fades in over 120 ms; the outline fades out 80 ms in, over 70 ms.
  /// Deactivating mirrors it: outline back over 70 ms, solid out 30 ms in.
  static const Duration activateDuration = Duration(milliseconds: 150);

  /// Duration of the solid fade-in on activation.
  static const Duration solidInDuration = Duration(milliseconds: 120);

  /// Duration of the outline fade-in on deactivation.
  static const Duration outlineInDuration = Duration(milliseconds: 70);

  /// Easing of the solid fade on activation.
  static const Curve solidCurve = Cubic(0.22, 1, 0.36, 1);

  /// Easing of the solid fade-out on deactivation (starts 30 ms in).
  static const Curve solidOutCurve = Interval(0.2, 1, curve: solidCurve);

  /// Timing of the outline fade-out on activation (starts 80 ms in).
  static const Curve outlineOutCurve = Interval(80 / 150, 1);

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final hairlineTheme = HairlineIconTheme.of(context);
    final extent = size ?? iconTheme.size ?? defaultSize;
    if (!extent.isFinite || extent < 0) {
      throw ArgumentError.value(
        extent,
        'size',
        'must be finite and not negative',
      );
    }
    final resolvedColor = color ?? _themeColor(iconTheme);
    final canAnimate =
        (animate ?? hairlineTheme.animate) &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    final isActive = active;
    final Widget glyph = !icon.hasDistinctSolid
        ? _paintLayers(extent, resolvedColor, 1, 0)
        : isActive == null
        ? _paint(extent, resolvedColor, _staticSolid(hairlineTheme) ? 1 : 0)
        : _crossfade(extent, resolvedColor, isActive, canAnimate);

    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: glyph)
        : Semantics(
            label: label,
            image: true,
            child: ExcludeSemantics(child: glyph),
          );
  }

  bool _staticSolid(HairlineIconTheme theme) =>
      (variant ?? theme.variant) == HairlineIconVariant.solid;

  /// Same resolution as [Icon]: the theme colour scaled by the theme opacity.
  Color _themeColor(IconThemeData theme) {
    final base = theme.color ?? const IconThemeData.fallback().color!;
    final opacity = theme.opacity ?? 1;
    return opacity == 1 ? base : base.withValues(alpha: base.a * opacity);
  }

  /// Each layer runs its own implicit animation, so an interrupted toggle
  /// continues from the current opacity, like CSS transitions.
  Widget _crossfade(
    double extent,
    Color color,
    bool isActive,
    bool canAnimate,
  ) {
    final target = isActive ? 1.0 : 0.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: target, end: target),
      duration: !canAnimate
          ? Duration.zero
          : isActive
          ? solidInDuration
          : activateDuration,
      curve: isActive ? solidCurve : solidOutCurve,
      builder: (context, solidOpacity, _) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 1 - target, end: 1 - target),
        duration: !canAnimate
            ? Duration.zero
            : isActive
            ? activateDuration
            : outlineInDuration,
        curve: isActive ? outlineOutCurve : Curves.linear,
        builder: (context, outlineOpacity, _) =>
            _paintLayers(extent, color, outlineOpacity, solidOpacity),
      ),
    );
  }

  Widget _paint(double extent, Color color, double solidOpacity) =>
      _paintLayers(extent, color, 1 - solidOpacity, solidOpacity);

  Widget _paintLayers(
    double extent,
    Color color,
    double outlineOpacity,
    double solidOpacity,
  ) {
    return SizedBox.square(
      dimension: extent,
      child: CustomPaint(
        painter: HairlineIconPainter(
          icon: icon,
          color: color,
          outlineOpacity: outlineOpacity.clamp(0, 1),
          solidOpacity: solidOpacity.clamp(0, 1),
        ),
      ),
    );
  }
}
