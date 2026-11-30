import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hairline_icons_flutter/hairline_icons_flutter.dart';

const _size = 48.0;
const _scale = _size / 20;

/// Renders [icon] at 48 px and returns a lookup of the alpha at a point in
/// 20 px grid units.
Future<int Function(double, double)> _render(
  WidgetTester tester,
  HairlineIconData icon, {
  double outline = 1,
  double solid = 0,
}) async {
  final recorder = PictureRecorder();
  HairlineIconPainter(
    icon: icon,
    color: const Color(0xFFFFFFFF),
    outlineOpacity: outline,
    solidOpacity: solid,
  ).paint(Canvas(recorder), const Size.square(_size));
  final picture = recorder.endRecording();
  final bytes = (await tester.runAsync(() async {
    final image = await picture.toImage(_size.toInt(), _size.toInt());
    final data = await image.toByteData(format: ImageByteFormat.rawRgba);
    image.dispose();
    return data;
  }))!;
  picture.dispose();
  final pixels = Uint8List.view(bytes.buffer);
  return (num x, num y) {
    final px = (x * _scale).floor();
    final py = (y * _scale).floor();
    return pixels[(py * _size.toInt() + px) * 4 + 3];
  };
}

void main() {
  testWidgets('outline home is hollow and stroked', (tester) async {
    final alpha = await _render(tester, HairlineIcons.home);

    expect(alpha(10, 10), 0, reason: 'inside the house is empty');
    expect(alpha(10, 17), greaterThan(200), reason: 'bottom edge is stroked');
    expect(alpha(10, 14), greaterThan(200), reason: 'the door line is stroked');
  });

  testWidgets('solid home fills in and the mask cuts the door line out', (
    tester,
  ) async {
    final alpha = await _render(
      tester,
      HairlineIcons.home,
      outline: 0,
      solid: 1,
    );

    expect(alpha(10, 10), greaterThan(200), reason: 'body is filled');
    expect(alpha(10, 14), 0, reason: 'door line is knocked out of the fill');
  });

  testWidgets('layer opacities scale the drawn alpha', (tester) async {
    final alpha = await _render(
      tester,
      HairlineIcons.home,
      outline: 0,
      solid: 0.5,
    );

    expect(alpha(10, 10), inInclusiveRange(120, 135));
  });

  testWidgets('nothing is drawn when both layers are transparent', (
    tester,
  ) async {
    final alpha = await _render(
      tester,
      HairlineIcons.home,
      outline: 0,
      solid: 0,
    );

    expect(alpha(10, 10), 0);
    expect(alpha(10, 17), 0);
  });

  test('repaints only when an input changes', () {
    HairlineIconPainter painter({
      double outline = 1,
      Color color = const Color(0xFFFFFFFF),
    }) => HairlineIconPainter(
      icon: HairlineIcons.home,
      color: color,
      outlineOpacity: outline,
      solidOpacity: 0,
    );

    expect(painter().shouldRepaint(painter()), isFalse);
    expect(painter().shouldRepaint(painter(outline: 0.5)), isTrue);
    expect(
      painter().shouldRepaint(painter(color: const Color(0xFF000000))),
      isTrue,
    );
  });
}
