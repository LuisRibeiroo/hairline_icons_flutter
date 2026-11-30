import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hairline_icons_flutter/hairline_icons_flutter.dart';

void main() {
  group('HairlineMetrics', () {
    test('uses the 16 px grid up to 17 px and the 20 px grid above', () {
      expect(HairlineMetrics.gridFor(16), 16);
      expect(HairlineMetrics.gridFor(17), 16);
      expect(HairlineMetrics.gridFor(17.01), 20);
      expect(HairlineMetrics.gridFor(48), 20);
    });

    test('matches the upstream iconStroke curve', () {
      expect(HairlineMetrics.strokeWidthFor(12), 1.5);
      expect(HairlineMetrics.strokeWidthFor(16), 1.5);
      expect(HairlineMetrics.strokeWidthFor(18), 1.75);
      expect(HairlineMetrics.strokeWidthFor(20), 1.75);
      expect(
        HairlineMetrics.strokeWidthFor(48),
        closeTo(1.75 * math.pow(2.4, -0.4), 1e-9),
      );
    });

    test('stroke thins monotonically past 20 px', () {
      final widths = [
        24.0,
        32.0,
        48.0,
        96.0,
      ].map(HairlineMetrics.strokeWidthFor).toList();
      for (var i = 1; i < widths.length; i++) {
        expect(widths[i], lessThan(widths[i - 1]));
      }
    });

    test('rejects non-positive and non-finite sizes', () {
      expect(() => HairlineMetrics.strokeWidthFor(0), throwsArgumentError);
      expect(() => HairlineMetrics.strokeWidthFor(-4), throwsArgumentError);
      expect(
        () => HairlineMetrics.strokeWidthFor(double.nan),
        throwsArgumentError,
      );
      expect(
        () => HairlineMetrics.strokeWidthFor(double.infinity),
        throwsArgumentError,
      );
    });
  });
}
