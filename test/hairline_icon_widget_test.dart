import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:hairline_icons_flutter/hairline_icons_flutter.dart';

const _red = Color(0xFFFF0000);

Future<void> _pump(
  WidgetTester tester,
  Widget icon, {
  bool disableAnimations = false,
  IconThemeData iconTheme = const IconThemeData(),
}) {
  return tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: IconTheme.merge(
          data: iconTheme,
          child: Center(child: icon),
        ),
      ),
    ),
  );
}

HairlineIconPainter _painter(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(HairlineIcon),
      matching: find.byType(CustomPaint),
    ),
  );
  return paint.painter! as HairlineIconPainter;
}

Widget _toggle(bool active, {bool? animate}) => HairlineIcon(
  HairlineIcons.bell,
  size: 20,
  active: active,
  animate: animate,
);

void main() {
  group('size', () {
    testWidgets('keeps the exact size, without snapping', (tester) async {
      for (final size in [10.0, 17.0, 23.0, 61.5]) {
        await _pump(tester, HairlineIcon(HairlineIcons.bell, size: size));
        expect(tester.getSize(find.byType(HairlineIcon)), Size.square(size));
      }
    });

    testWidgets('defaults to 24 px like Icon', (tester) async {
      await _pump(tester, const HairlineIcon(HairlineIcons.bell));

      expect(tester.getSize(find.byType(HairlineIcon)), const Size.square(24));
      expect(HairlineIcon.defaultSize, 24);
    });

    testWidgets('renders nothing at size 0', (tester) async {
      await _pump(tester, const HairlineIcon(HairlineIcons.bell, size: 0));

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(HairlineIcon)), Size.zero);
    });

    testWidgets('rejects negative and non-finite sizes', (tester) async {
      for (final size in [-1.0, double.infinity, double.nan]) {
        await _pump(tester, HairlineIcon(HairlineIcons.bell, size: size));
        expect(tester.takeException(), isArgumentError);
      }
    });

    testWidgets('works without a MediaQuery ancestor', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: HairlineIcon(HairlineIcons.bell, active: true)),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(_painter(tester).solidOpacity, 1);
    });

    testWidgets('defaults to the ambient IconTheme size', (tester) async {
      await _pump(
        tester,
        const HairlineIcon(HairlineIcons.bell),
        iconTheme: const IconThemeData(size: 32),
      );

      expect(tester.getSize(find.byType(HairlineIcon)), const Size.square(32));
    });
  });

  group('color', () {
    testWidgets('uses the explicit colour', (tester) async {
      await _pump(tester, const HairlineIcon(HairlineIcons.bell, color: _red));

      expect(_painter(tester).color, _red);
    });

    testWidgets('inherits IconTheme colour scaled by its opacity', (
      tester,
    ) async {
      await _pump(
        tester,
        const HairlineIcon(HairlineIcons.bell),
        iconTheme: const IconThemeData(color: _red, opacity: 0.5),
      );

      expect(_painter(tester).color, _red.withValues(alpha: 0.5));
    });
  });

  group('variant', () {
    testWidgets('draws the outline by default', (tester) async {
      await _pump(tester, const HairlineIcon(HairlineIcons.bell));

      expect(_painter(tester).outlineOpacity, 1);
      expect(_painter(tester).solidOpacity, 0);
    });

    testWidgets('draws the solid variant on request', (tester) async {
      await _pump(
        tester,
        const HairlineIcon(
          HairlineIcons.bell,
          variant: HairlineIconVariant.solid,
        ),
      );

      expect(_painter(tester).outlineOpacity, 0);
      expect(_painter(tester).solidOpacity, 1);
    });

    testWidgets('takes the default variant from HairlineIconTheme', (
      tester,
    ) async {
      await _pump(
        tester,
        const HairlineIconTheme(
          variant: HairlineIconVariant.solid,
          child: HairlineIcon(HairlineIcons.bell),
        ),
      );

      expect(_painter(tester).solidOpacity, 1);
    });

    testWidgets('icons without a distinct solid always show the outline', (
      tester,
    ) async {
      await _pump(
        tester,
        const HairlineIcon(
          HairlineIcons.check,
          variant: HairlineIconVariant.solid,
        ),
      );
      expect(_painter(tester).outlineOpacity, 1);

      await _pump(
        tester,
        const HairlineIcon(HairlineIcons.check, active: true),
      );
      expect(_painter(tester).outlineOpacity, 1);
    });
  });

  group('active crossfade', () {
    testWidgets('starts settled without animating', (tester) async {
      await _pump(tester, _toggle(true));

      expect(_painter(tester).solidOpacity, 1);
      expect(_painter(tester).outlineOpacity, 0);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('activating fades solid in first, then the outline out', (
      tester,
    ) async {
      await _pump(tester, _toggle(false));
      await _pump(tester, _toggle(true));

      await tester.pump(const Duration(milliseconds: 60));
      expect(_painter(tester).solidOpacity, inExclusiveRange(0.5, 1));
      expect(_painter(tester).outlineOpacity, 1, reason: 'outline waits 80 ms');

      await tester.pump(const Duration(milliseconds: 55)); // 115 ms
      expect(_painter(tester).outlineOpacity, inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(_painter(tester).solidOpacity, 1);
      expect(_painter(tester).outlineOpacity, 0);
    });

    testWidgets(
      'deactivating brings the outline back first, then fades solid out',
      (tester) async {
        await _pump(tester, _toggle(true));
        await _pump(tester, _toggle(false));

        await tester.pump(const Duration(milliseconds: 20));
        expect(_painter(tester).outlineOpacity, inExclusiveRange(0, 1));
        expect(_painter(tester).solidOpacity, 1, reason: 'solid waits 30 ms');

        await tester.pump(const Duration(milliseconds: 60)); // 80 ms
        expect(_painter(tester).outlineOpacity, 1);
        expect(_painter(tester).solidOpacity, inExclusiveRange(0, 1));

        await tester.pumpAndSettle();
        expect(_painter(tester).solidOpacity, 0);
      },
    );

    testWidgets('animate: false swaps instantly', (tester) async {
      await _pump(tester, _toggle(false, animate: false));
      await _pump(tester, _toggle(true, animate: false));
      await tester.pump();

      expect(_painter(tester).solidOpacity, 1);
      expect(_painter(tester).outlineOpacity, 0);
    });

    testWidgets('HairlineIconTheme(animate: false) disables the subtree', (
      tester,
    ) async {
      Widget tree(bool active) =>
          HairlineIconTheme(animate: false, child: _toggle(active));
      await _pump(tester, tree(false));
      await _pump(tester, tree(true));
      await tester.pump();

      expect(_painter(tester).solidOpacity, 1);
    });

    testWidgets('an explicit animate: true beats the theme default', (
      tester,
    ) async {
      Widget tree(bool active) => HairlineIconTheme(
        animate: false,
        child: _toggle(active, animate: true),
      );
      await _pump(tester, tree(false));
      await _pump(tester, tree(true));
      await tester.pump(const Duration(milliseconds: 60));

      expect(_painter(tester).solidOpacity, inExclusiveRange(0, 1));
    });

    testWidgets('platform reduce-motion always disables the animation', (
      tester,
    ) async {
      await _pump(
        tester,
        _toggle(false, animate: true),
        disableAnimations: true,
      );
      await _pump(
        tester,
        _toggle(true, animate: true),
        disableAnimations: true,
      );
      await tester.pump();

      expect(_painter(tester).solidOpacity, 1);
      expect(_painter(tester).outlineOpacity, 0);
    });
  });

  group('semantics', () {
    testWidgets('is hidden from screen readers without a label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, const HairlineIcon(HairlineIcons.bell));

      expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
      handle.dispose();
    });

    testWidgets('is announced as an image with a label', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        const HairlineIcon(HairlineIcons.bell, semanticLabel: 'Notificações'),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Notificações')),
        matchesSemantics(label: 'Notificações', isImage: true),
      );
      handle.dispose();
    });
  });
}
