import 'dart:ui';

/// Parses the normalised path data emitted by `tool/generate.mjs`:
/// absolute `M x y`, `L x y`, `C x1 y1 x2 y2 x y`, `Q x1 y1 x y` and `Z`.
///
/// Anything else throws a [FormatException]: the generator guarantees this
/// subset, so other input means stale or hand-edited generated code.
abstract final class HairlinePathParser {
  static final Expando<Path> _cache = Expando<Path>('hairline paths');

  static const Map<String, int> _arity = {
    'M': 2,
    'L': 2,
    'C': 6,
    'Q': 4,
    'Z': 0,
  };
  static final RegExp _token = RegExp(r'[MLCQZ]|-?(?:\d+\.?\d*|\.\d+)');

  /// Path for [owner]'s [data], parsed once and reused (owners are const
  /// glyph shapes, so the cache lives as long as the icon is in use).
  static Path cached(Object owner, String data) =>
      _cache[owner] ??= parse(data);

  /// Parses [data] into a new [Path], throwing a [FormatException] on anything outside the subset.
  static Path parse(String data) {
    final tokens = _tokenize(data);
    final path = Path();
    var i = 0;
    while (i < tokens.length) {
      final command = tokens[i++];
      final arity = _arity[command];
      if (arity == null) {
        throw FormatException('Expected a path command', data, i - 1);
      }
      if (i + arity > tokens.length) {
        throw FormatException('Command $command needs $arity numbers', data);
      }
      final n = [for (var k = 0; k < arity; k++) _number(tokens[i + k], data)];
      i += arity;
      switch (command) {
        case 'M':
          path.moveTo(n[0], n[1]);
        case 'L':
          path.lineTo(n[0], n[1]);
        case 'C':
          path.cubicTo(n[0], n[1], n[2], n[3], n[4], n[5]);
        case 'Q':
          path.quadraticBezierTo(n[0], n[1], n[2], n[3]);
        case 'Z':
          path.close();
      }
    }
    return path;
  }

  static List<String> _tokenize(String data) {
    final tokens = [for (final m in _token.allMatches(data)) m[0]!];
    final leftover = data.replaceAll(_token, '').trim();
    if (leftover.isNotEmpty) {
      throw FormatException('Unexpected characters "$leftover"', data);
    }
    if (tokens.isEmpty || tokens.first != 'M') {
      throw FormatException('Path must start with M', data);
    }
    return tokens;
  }

  static double _number(String token, String data) {
    final value = double.tryParse(token);
    if (value == null) {
      throw FormatException('Expected a number, got $token', data);
    }
    return value;
  }
}
