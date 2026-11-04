// Halftone line icons: Lucide (ISC) 24×24 glyphs drawn with one round stroke
// (1.75 at every size), filled when `.on` for the fillable ones (heart, bookmark).
// The glyph data is generated into lucide_glyphs.dart.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

part 'lucide_glyphs.dart';

/// The one stroke width of every Halftone icon.
const double kHalftoneIconStroke = 1.75;

/// Shows the Lucide licence on the app's licences page.
void registerLucideLicense() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Lucide'], await rootBundle.loadString('assets/licenses/LUCIDE-LICENSE.txt'));
  });
}

class HalftoneGlyph {
  final List<String> paths;
  final List<(double, double, double)> circles;
  final List<(double, double)> dots;
  final bool fillable;

  const HalftoneGlyph(this.paths, {this.circles = const [], this.dots = const [], this.fillable = false});
}

/// Draws a [HalftoneGlyph]. Size defaults to the ambient [IconTheme] (20px in the prototype).
class HIcon extends StatelessWidget {
  final HalftoneGlyph glyph;
  final double? size;
  final Color? color;
  final bool filled;
  final double strokeWidth;
  final String? semanticLabel;

  const HIcon(this.glyph,
      {super.key, this.size, this.color, this.filled = false, this.strokeWidth = kHalftoneIconStroke, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 20;
    final c = color ?? theme.color ?? DefaultTextStyle.of(context).style.color ?? const Color(0xFF111110);
    Widget w = SizedBox(
      width: s,
      height: s,
      child: CustomPaint(painter: _GlyphPainter(glyph, c, filled && glyph.fillable, strokeWidth)),
    );
    if (semanticLabel != null) {
      w = Semantics(label: semanticLabel, child: ExcludeSemantics(child: w));
    } else {
      w = ExcludeSemantics(child: w);
    }
    return w;
  }
}

class _GlyphPainter extends CustomPainter {
  final HalftoneGlyph glyph;
  final Color color;
  final bool filled;
  final double strokeWidth;

  _GlyphPainter(this.glyph, this.color, this.filled, this.strokeWidth);

  static final Map<String, Path> _cache = {};

  @override
  void paint(Canvas canvas, Size size) {
    // A glyph is square: draw it in the largest centered square, so that a box stretched by its parent (such as a
    // Positioned with left and right) does not blow the glyph up to the box width and spill over what is around it
    final side = math.min(size.width, size.height);
    final scale = side / 24;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(scale);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (final d in glyph.paths) {
      final p = _cache.putIfAbsent(d, () => parseSvgPath(d));
      if (filled) canvas.drawPath(p, fill);
      canvas.drawPath(p, stroke);
    }
    for (final (cx, cy, r) in glyph.circles) {
      canvas.drawCircle(Offset(cx, cy), r, stroke);
    }
    for (final (x, y) in glyph.dots) {
      canvas.drawCircle(Offset(x, y), math.max(1.2, strokeWidth * .75), fill);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) =>
      old.glyph != glyph || old.color != color || old.filled != filled || old.strokeWidth != strokeWidth;
}

/// Minimal SVG path parser (M L H V C S A Z, absolute and relative), enough for the Halftone symbols.
Path parseSvgPath(String d) {
  final tokens = RegExp(r'[MmLlHhVvCcSsQqTtAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?')
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList();
  final path = Path();
  var i = 0;
  var cmd = 'M';
  double x = 0, y = 0, sx = 0, sy = 0;
  double? lastCx, lastCy;
  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (isCmd(tokens[i])) {
      cmd = tokens[i++];
      if (cmd == 'Z' || cmd == 'z') {
        path.close();
        x = sx;
        y = sy;
        lastCx = null;
        continue;
      }
    }
    final rel = cmd == cmd.toLowerCase();
    switch (cmd.toUpperCase()) {
      case 'M':
        var nx = n(), ny = n();
        if (rel) {
          nx += x;
          ny += y;
        }
        path.moveTo(nx, ny);
        x = sx = nx;
        y = sy = ny;
        // subsequent pairs are implicit line-tos
        cmd = rel ? 'l' : 'L';
        lastCx = null;
      case 'L':
        var nx = n(), ny = n();
        if (rel) {
          nx += x;
          ny += y;
        }
        path.lineTo(nx, ny);
        x = nx;
        y = ny;
        lastCx = null;
      case 'H':
        var nx = n();
        if (rel) nx += x;
        path.lineTo(nx, y);
        x = nx;
        lastCx = null;
      case 'V':
        var ny = n();
        if (rel) ny += y;
        path.lineTo(x, ny);
        y = ny;
        lastCx = null;
      case 'C':
        var x1 = n(), y1 = n(), x2 = n(), y2 = n(), nx = n(), ny = n();
        if (rel) {
          x1 += x;
          y1 += y;
          x2 += x;
          y2 += y;
          nx += x;
          ny += y;
        }
        path.cubicTo(x1, y1, x2, y2, nx, ny);
        lastCx = x2;
        lastCy = y2;
        x = nx;
        y = ny;
      case 'S':
        var x2 = n(), y2 = n(), nx = n(), ny = n();
        if (rel) {
          x2 += x;
          y2 += y;
          nx += x;
          ny += y;
        }
        final x1 = lastCx == null ? x : 2 * x - lastCx;
        final y1 = lastCy == null || lastCx == null ? y : 2 * y - lastCy;
        path.cubicTo(x1, y1, x2, y2, nx, ny);
        lastCx = x2;
        lastCy = y2;
        x = nx;
        y = ny;
      case 'Q':
        var x1 = n(), y1 = n(), nx = n(), ny = n();
        if (rel) {
          x1 += x;
          y1 += y;
          nx += x;
          ny += y;
        }
        path.quadraticBezierTo(x1, y1, nx, ny);
        lastCx = x1;
        lastCy = y1;
        x = nx;
        y = ny;
      case 'T':
        final x1 = lastCx == null ? x : 2 * x - lastCx;
        final y1 = lastCy == null ? y : 2 * y - lastCy;
        var nx = n(), ny = n();
        if (rel) {
          nx += x;
          ny += y;
        }
        path.quadraticBezierTo(x1, y1, nx, ny);
        lastCx = x1;
        lastCy = y1;
        x = nx;
        y = ny;
      case 'A':
        final rx = n(), ry = n(), rot = n(), large = n(), sweep = n();
        var nx = n(), ny = n();
        if (rel) {
          nx += x;
          ny += y;
        }
        path.arcToPoint(Offset(nx, ny),
            radius: Radius.elliptical(rx, ry), rotation: rot, largeArc: large != 0, clockwise: sweep != 0);
        x = nx;
        y = ny;
        lastCx = null;
      default:
        i++;
    }
  }
  return path;
}

/// Material icon data drawn with the Lucide glyph that means the same thing.
HalftoneGlyph? halftoneGlyphFor(IconData? icon) => icon == null ? null : _lucideForMaterial[icon];

/// An [Icon] that draws the Halftone line glyph for the icons it knows (keeping
/// the [IconData], so finders and semantics still see the same icon) and falls
/// back to the Material glyph otherwise.
class HalftoneIcon extends Icon {
  final double strokeWidth;

  const HalftoneIcon(super.icon,
      {super.key, super.size, super.color, super.semanticLabel, super.fill, this.strokeWidth = kHalftoneIconStroke});

  bool get _filled => icon == Icons.favorite || icon == Icons.bookmark || (fill ?? 0) > 0;

  @override
  Widget build(BuildContext context) {
    final glyph = halftoneGlyphFor(icon);
    if (glyph == null) return super.build(context);
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 20;
    return HIcon(
      glyph,
      size: s,
      color: color ?? theme.color,
      filled: _filled,
      strokeWidth: strokeWidth,
      semanticLabel: semanticLabel,
    );
  }
}
