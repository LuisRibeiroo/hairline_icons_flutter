import 'package:flutter/rendering.dart';

import 'hairline_glyph.dart';
import 'hairline_icon_data.dart';
import 'hairline_metrics.dart';
import 'hairline_path_parser.dart';

/// Paints a Hairline icon: the outline and solid drawings at their own
/// opacities (both are painted only mid-crossfade), in [color].
class HairlineIconPainter extends CustomPainter {
  /// Creates a painter for [icon] in [color].
  HairlineIconPainter({
    required this.icon,
    required this.color,
    required this.outlineOpacity,
    required this.solidOpacity,
  });

  /// The icon to paint.
  final HairlineIconData icon;

  /// Colour of every shape.
  final Color color;

  /// Opacity of the outline drawing, from 0 to 1.
  final double outlineOpacity;

  /// Opacity of the solid drawing, from 0 to 1. Ignored when the icon has no distinct solid.
  final double solidOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final extent = size.shortestSide;
    if (extent <= 0) return;
    final small = HairlineMetrics.usesSmallGrid(extent);
    final grid = HairlineMetrics.gridFor(extent);
    final paints = _Paints(color, HairlineMetrics.strokeWidthFor(extent));
    final bounds = Rect.fromLTWH(0, 0, grid, grid);

    canvas.save();
    canvas.translate((size.width - extent) / 2, (size.height - extent) / 2);
    canvas.scale(extent / grid);
    canvas.clipRect(bounds);
    final outline = icon.glyph(
      variant: HairlineIconVariant.outline,
      smallGrid: small,
    );
    _paintGlyph(canvas, outline, outlineOpacity, paints, bounds);
    if (icon.hasDistinctSolid) {
      final solid = icon.glyph(
        variant: HairlineIconVariant.solid,
        smallGrid: small,
      );
      _paintGlyph(canvas, solid, solidOpacity, paints, bounds);
    }
    canvas.restore();
  }

  void _paintGlyph(
    Canvas canvas,
    HairlineGlyph glyph,
    double opacity,
    _Paints paints,
    Rect bounds,
  ) {
    if (opacity <= 0) return;
    final layered = opacity < 1;
    if (layered) {
      canvas.saveLayer(
        bounds,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    for (final node in glyph.nodes) {
      switch (node) {
        case HairlineShape():
          _paintShape(canvas, node, paints);
        case HairlineMaskGroup():
          _paintMaskGroup(canvas, node, paints, bounds);
      }
    }
    if (layered) canvas.restore();
  }

  void _paintShape(Canvas canvas, HairlineShape shape, _Paints paints) {
    final path = HairlinePathParser.cached(shape, shape.path);
    if (shape.fill) canvas.drawPath(path, paints.fill);
    if (shape.stroke) canvas.drawPath(path, paints.stroke);
  }

  /// Content goes in one layer, the mask in a `dstIn` layer above it: reveal
  /// shapes paint opaque, cut shapes erase with `dstOut`, in source order.
  void _paintMaskGroup(
    Canvas canvas,
    HairlineMaskGroup group,
    _Paints paints,
    Rect bounds,
  ) {
    canvas.saveLayer(bounds, Paint());
    for (final shape in group.children) {
      _paintShape(canvas, shape, paints);
    }
    canvas.saveLayer(bounds, Paint()..blendMode = BlendMode.dstIn);
    for (final shape in group.mask) {
      _paintMaskShape(canvas, shape);
    }
    canvas.restore();
    canvas.restore();
  }

  void _paintMaskShape(Canvas canvas, HairlineMaskShape shape) {
    final path = HairlinePathParser.cached(shape, shape.path);
    final blend = shape.reveal ? BlendMode.srcOver : BlendMode.dstOut;
    if (shape.fill) {
      canvas.drawPath(path, _maskPaint(blend));
    }
    final width = shape.strokeWidth;
    if (width != null) {
      canvas.drawPath(
        path,
        _maskPaint(blend)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = shape.roundCap ? StrokeCap.round : StrokeCap.butt
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  Paint _maskPaint(BlendMode blend) => Paint()
    ..color = const Color(0xFF000000)
    ..blendMode = blend
    ..isAntiAlias = true;

  @override
  bool shouldRepaint(HairlineIconPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.color != color ||
      oldDelegate.outlineOpacity != outlineOpacity ||
      oldDelegate.solidOpacity != solidOpacity;
}

/// The two icon-colour paints shared by every shape of one paint pass.
class _Paints {
  _Paints(Color color, double strokeWidth)
    : fill = Paint()
        ..color = color
        ..isAntiAlias = true,
      stroke = Paint()
        ..color = color
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  final Paint fill;
  final Paint stroke;
}
