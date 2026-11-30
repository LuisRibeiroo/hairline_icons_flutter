# hairline_icons_flutter

[![pub package](https://img.shields.io/pub/v/hairline_icons_flutter.svg)](https://pub.dev/packages/hairline_icons_flutter)
[![CI](https://github.com/LuisRibeiroo/hairline_icons_flutter/actions/workflows/ci.yml/badge.svg)](https://github.com/LuisRibeiroo/hairline_icons_flutter/actions/workflows/ci.yml)

[Hairline Icons](https://hairlineui.com/icons) for Flutter: **1000 icons**, each
with an outline and a solid drawing, rendered as vector paths with the
upstream optical sizing.

- **No assets, no SVG parsing at runtime.** Icons ship as generated Dart
  constants and are drawn with a `CustomPainter`.
- **Tree-shaken.** Only the icons you reference end up in release builds.
- **Optical sizing.** At 17 px and below the 16 px drawing is used; above that
  the 20 px drawing, with the stroke thinning as icons grow.
- **Animated active state.** `active: true` crossfades outline → solid with the
  upstream timings, and respects the platform "reduce motion" setting.
- **Works like `Icon`.** Size and colour come from the ambient `IconTheme`.
  Only `package:flutter/widgets.dart` is needed, so it works with Material,
  Cupertino or neither.

![Gallery](https://raw.githubusercontent.com/LuisRibeiroo/hairline_icons_flutter/main/doc/screenshots/gallery.png)

> This is an unofficial port. The icon designs belong to
> [Hairline UI](https://github.com/Hairline-UI/hairline-icons) (MIT).

## Install

```bash
flutter pub add hairline_icons_flutter
```

## Usage

```dart
import 'package:hairline_icons_flutter/hairline_icons_flutter.dart';

HairlineIcon(HairlineIcons.bell);                                    // outline, IconTheme size/colour
HairlineIcon(HairlineIcons.bell, size: 20, color: Colors.white);
HairlineIcon(HairlineIcons.bell, variant: HairlineIconVariant.solid);
HairlineIcon(HairlineIcons.bell, active: isSelected);                 // animated outline ↔ solid
HairlineIcon(HairlineIcons.bell, active: isSelected, animate: false); // instant swap
HairlineIcon(HairlineIcons.bell, semanticLabel: 'Notifications');     // announced by screen readers
```

Icon names are the upstream kebab-case names in camelCase (`circle-check` →
`HairlineIcons.circleCheck`). Names that clash with Dart keywords get an `Icon`
suffix. Each constant's doc comment lists its group, keywords and the Lucide
icon it replaces, so IDE autocomplete doubles as search.

### Subtree defaults

```dart
HairlineIconTheme(
  variant: HairlineIconVariant.solid, // used when `active` is null
  animate: false,                     // turn off the crossfade
  child: ...,
)
```

Without a `HairlineIconTheme` ancestor, icons draw the outline and animate.

### Sizing

`size` is used as-is (no snapping); it defaults to `IconTheme.size`, then 24.
Apps with a fixed icon scale can wrap `HairlineIcon` in their own widget that
snaps sizes to their design tokens.

### Listing every icon

```dart
import 'package:hairline_icons_flutter/catalog.dart';

for (final MapEntry(key: name, value: icon) in hairlineIconCatalog.entries) { ... }
```

Importing `catalog.dart` keeps **all** icons in the build, so use it only in
galleries, pickers and tests. The [example](example/) is a searchable gallery.

### Custom rendering

`HairlineIconPainter` is exported, so you can paint icons onto your own
canvas, and `HairlineMetrics` exposes the grid and stroke rules.

## Versioning

| Package | Hairline Icons |
|---|---|
| 0.1.0 | 0.1.0 (`c4dae8e`) |

## Contributing

The SVG sources live in `third_party/hairline-icons` (not published). After
changing them or `tool/generate.mjs`:

```bash
node tool/generate.mjs           # regenerate lib/src/*.g.dart
node tool/generate.mjs --check   # CI: fails when generated files are stale
flutter test
```

To move to a new upstream release: `tool/update_upstream.sh <commit-or-tag>`.

## License

MIT for this package. Icon designs: MIT, © Hairline UI. See [LICENSE](LICENSE).
