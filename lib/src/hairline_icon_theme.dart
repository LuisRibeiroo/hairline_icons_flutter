import 'package:flutter/widgets.dart';

import 'hairline_icon_data.dart';

/// Subtree defaults for `HairlineIcon`.
///
/// ```dart
/// HairlineIconTheme(animate: false, child: ...) // instant outline ↔ solid swaps
/// HairlineIconTheme(variant: HairlineIconVariant.solid, child: ...)
/// ```
///
/// Without an ancestor, icons animate and draw the outline variant. The
/// platform "reduce motion" setting always disables the animation.
class HairlineIconTheme extends InheritedWidget {
  /// Sets icon defaults for [child]'s subtree.
  const HairlineIconTheme({
    super.key,
    this.animate = true,
    this.variant = HairlineIconVariant.outline,
    required super.child,
  });

  /// Whether `HairlineIcon.active` changes crossfade.
  final bool animate;

  /// Variant drawn when `HairlineIcon.active` is null.
  final HairlineIconVariant variant;

  static const HairlineIconTheme _fallback = HairlineIconTheme(
    child: SizedBox.shrink(),
  );

  /// The nearest ancestor theme, or the defaults (animate, outline) without one.
  static HairlineIconTheme of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HairlineIconTheme>() ??
      _fallback;

  @override
  bool updateShouldNotify(HairlineIconTheme oldWidget) =>
      animate != oldWidget.animate || variant != oldWidget.variant;
}
