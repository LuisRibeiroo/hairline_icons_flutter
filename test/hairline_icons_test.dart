import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hairline_icons_flutter/catalog.dart';
import 'package:hairline_icons_flutter/hairline_icons_flutter.dart';
import 'package:hairline_icons_flutter/src/hairline_path_parser.dart';

Iterable<(HairlineGlyph, double)> _glyphs(HairlineIconData icon) sync* {
  yield (icon.outline20, 20);
  yield (icon.outline16, 16);
  if (icon.solid20 case final solid?) yield (solid, 20);
  if (icon.solid16 case final solid?) yield (solid, 16);
}

Iterable<String> _paths(HairlineGlyph glyph) sync* {
  for (final node in glyph.nodes) {
    switch (node) {
      case HairlineShape(:final path):
        yield path;
      case HairlineMaskGroup(:final children, :final mask):
        yield* children.map((c) => c.path);
        yield* mask.map((m) => m.path);
    }
  }
}

void main() {
  test('catalog holds all 1000 upstream icons with unique names', () {
    expect(hairlineIconCatalog, hasLength(1000));
    expect(
      hairlineIconCatalog.values.map((i) => i.name).toSet(),
      hasLength(1000),
    );
    for (final MapEntry(:key, :value) in hairlineIconCatalog.entries) {
      expect(value.name, key);
    }
  });

  test('every path of every glyph parses and stays near its grid', () {
    for (final icon in hairlineIconCatalog.values) {
      for (final (glyph, grid) in _glyphs(icon)) {
        expect(glyph.nodes, isNotEmpty, reason: icon.name);
        for (final data in _paths(glyph)) {
          final bounds = HairlinePathParser.parse(data).getBounds();
          // Mask knockouts may overshoot the grid by a stroke; nothing should go further.
          final limit = Rect.fromLTRB(-3, -3, grid + 3, grid + 3);
          expect(
            limit.expandToInclude(bounds),
            limit,
            reason: '${icon.name} $data',
          );
        }
      }
    }
  });

  test('every icon paints both variants on both grids without errors', () {
    for (final icon in hairlineIconCatalog.values) {
      for (final size in const [16.0, 20.0, 48.0]) {
        final recorder = PictureRecorder();
        HairlineIconPainter(
          icon: icon,
          color: const Color(0xFFFFFFFF),
          outlineOpacity: 0.5,
          solidOpacity: 0.5,
        ).paint(Canvas(recorder), Size.square(size));
        recorder.endRecording().dispose();
      }
    }
  });

  test('about three quarters of the icons have a distinct solid drawing', () {
    final distinct = hairlineIconCatalog.values
        .where((i) => i.hasDistinctSolid)
        .length;
    expect(distinct, 721);
  });
}
