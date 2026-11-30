import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hairline_icons_flutter/src/hairline_path_parser.dart';

void main() {
  group('HairlinePathParser.parse', () {
    test('parses M/L/Z into a closed polygon', () {
      final path = HairlinePathParser.parse('M2 2L18 2L18 18L2 18Z');

      expect(path.getBounds(), const Rect.fromLTRB(2, 2, 18, 18));
      expect(path.contains(const Offset(10, 10)), isTrue);
      expect(path.contains(const Offset(1, 1)), isFalse);
    });

    test('parses cubic and quadratic curves', () {
      final cubic = HairlinePathParser.parse('M0 10C0 0 20 0 20 10');
      final quad = HairlinePathParser.parse('M0 10Q10 0 20 10');

      expect(cubic.getBounds().left, 0);
      expect(cubic.getBounds().right, 20);
      expect(cubic.getBounds().top, lessThan(10));
      expect(quad.getBounds().top, lessThan(10));
    });

    test('accepts negative numbers and decimals without leading zero', () {
      final path = HairlinePathParser.parse('M-1.5 .5L3 -2');

      expect(path.getBounds(), const Rect.fromLTRB(-1.5, -2, 3, .5));
    });

    test('rejects commands outside the normalised subset', () {
      expect(
        () => HairlinePathParser.parse('M0 0A1 1 0 0 1 2 2'),
        throwsFormatException,
      );
      expect(() => HairlinePathParser.parse('M0 0l2 2'), throwsFormatException);
    });

    test(
      'rejects missing numbers, empty input and paths not starting with M',
      () {
        expect(() => HairlinePathParser.parse('M0 0L2'), throwsFormatException);
        expect(() => HairlinePathParser.parse(''), throwsFormatException);
        expect(() => HairlinePathParser.parse('L2 2'), throwsFormatException);
      },
    );
  });

  group('HairlinePathParser.cached', () {
    test('parses once per owner and reuses the path', () {
      final owner = Object();
      final first = HairlinePathParser.cached(owner, 'M0 0L1 1');

      expect(
        identical(HairlinePathParser.cached(owner, 'M0 0L1 1'), first),
        isTrue,
      );
      expect(
        identical(HairlinePathParser.cached(Object(), 'M0 0L1 1'), first),
        isFalse,
      );
    });
  });
}
