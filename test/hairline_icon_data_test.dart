import 'package:flutter_test/flutter_test.dart';
import 'package:hairline_icons_flutter/hairline_icons_flutter.dart';

void main() {
  group('HairlineIconData.glyph', () {
    test('picks the drawing for the grid and variant', () {
      const bell = HairlineIcons.bell;

      expect(
        bell.glyph(variant: HairlineIconVariant.outline, smallGrid: false),
        same(bell.outline20),
      );
      expect(
        bell.glyph(variant: HairlineIconVariant.outline, smallGrid: true),
        same(bell.outline16),
      );
      expect(
        bell.glyph(variant: HairlineIconVariant.solid, smallGrid: false),
        same(bell.solid20),
      );
      expect(
        bell.glyph(variant: HairlineIconVariant.solid, smallGrid: true),
        same(bell.solid16),
      );
    });

    test('falls back to the outline when there is no distinct solid', () {
      const check = HairlineIcons.check;

      expect(check.hasDistinctSolid, isFalse);
      expect(
        check.glyph(variant: HairlineIconVariant.solid, smallGrid: false),
        same(check.outline20),
      );
      expect(
        check.glyph(variant: HairlineIconVariant.solid, smallGrid: true),
        same(check.outline16),
      );
    });

    test('exposes the upstream name', () {
      expect(HairlineIcons.circleCheck.name, 'circle-check');
      expect(
        HairlineIcons.circleCheck.toString(),
        'HairlineIconData(circle-check)',
      );
    });
  });
}
