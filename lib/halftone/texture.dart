// Round 12: the feel of print. Everything here is static or fixed by a seed, so it never flickers, and costs nothing
// once drawn:
//
//   inkDot / inkRect     how every dot drawing lays down its ink: each dot sits a fraction off its place on the screen
//                        and spreads a little, the red plate is printed a hair off the black one. Both are smooth
//                        functions of where the dot is, so a dot that moves glides and a dot that rests stays put.
//   HalftonePaperCache   a paper grain tile, drawn once per tone and pixel ratio into an image and kept
//   HalftonePaper        lays that grain over the app, in one layer that is never repainted while scrolling
//   HalftonePress        press feedback: the pressed thing sinks a little and ink gathers under the finger
//   HalftoneImageFade    a photo that just arrived comes up from the plate instead of popping in
//
// With motion off the press feedback and the photo fade stay still; the grain and the misregistration are not motion
// and stay. Screen readers see none of it.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/tokens.dart';

// ---------------------------------------------------------------------------
// Ink on paper
// ---------------------------------------------------------------------------

/// How far a dot at [p] sits off its place: a smooth, fixed function of the place, never random per frame.
@visibleForTesting
Offset inkWobble(Offset p) {
  final x = p.dx, y = p.dy;
  final dx = math.sin(x * 1.37 + y * 2.11 + .7) * .6 + math.sin(x * .53 - y * .91 + 2.9) * .4;
  final dy = math.sin(x * 2.03 - y * 1.29 + 2.1) * .6 + math.sin(-x * .77 + y * .61 + 5.3) * .4;
  return Offset(dx, dy) * HInk.wobble;
}

/// How much a dot at [p] spreads (1 ± [HInk.spread]).
@visibleForTesting
double inkSpread(Offset p) => 1 + HInk.spread * math.sin(p.dx * .91 + p.dy * 1.73 + 4.2);

final _accents = {HalftoneColors.light.accent.toARGB32(), HalftoneColors.dark.accent.toARGB32()};

bool _isAccent(Paint paint) => _accents.contains(paint.color.withValues(alpha: 1).toARGB32());

/// Draws a dot as printed: off its place by [inkWobble], spread by [inkSpread], and the red plate off by
/// [HInk.registration].
void inkDot(Canvas canvas, Offset c, double r, Paint paint) {
  var at = c + inkWobble(c);
  if (_isAccent(paint)) at += HInk.registration;
  canvas.drawCircle(at, r * inkSpread(c), paint);
}

/// Draws a rectangle; the red square is printed on its own plate, [HInk.registration] off the black one.
void inkRect(Canvas canvas, Rect rect, Paint paint) {
  canvas.drawRect(_isAccent(paint) ? rect.shift(HInk.registration) : rect, paint);
}

// ---------------------------------------------------------------------------
// Paper grain
// ---------------------------------------------------------------------------

enum HalftonePaperTone { light, dark, black }

HalftonePaperTone halftonePaperToneOf(HalftoneColors h) => !h.isDark
    ? HalftonePaperTone.light
    : h.bg == const Color(0xFF000000)
        ? HalftonePaperTone.black
        : HalftonePaperTone.dark;

/// The paper grain, drawn once per tone and pixel ratio into a small image that tiles. The tile is the same on every
/// launch (a fixed seed), and its edges wrap, so no seam shows.
abstract final class HalftonePaperCache {
  /// The side of the tile, in physical pixels.
  static const int tilePixels = 160;

  static final Map<(HalftonePaperTone, int), ui.Image> _tiles = {};
  static int _generations = 0;

  /// How many tiles were drawn since the start (or the last [clear]). Tests check that scrolling and rebuilding never
  /// draw one again.
  static int get generations => _generations;

  /// The tile for [tone] at [devicePixelRatio], drawn the first time it is asked for.
  static ui.Image? tile(HalftonePaperTone tone, double devicePixelRatio) {
    final key = (tone, (devicePixelRatio * 4).round());
    final cached = _tiles[key];
    if (cached != null) return cached;
    try {
      final recorder = ui.PictureRecorder();
      _paintTile(Canvas(recorder), tone, devicePixelRatio);
      final picture = recorder.endRecording();
      final image = picture.toImageSync(tilePixels, tilePixels);
      picture.dispose();
      _generations++;
      return _tiles[key] = image;
    } catch (_) {
      return null;
    }
  }

  static void _paintTile(Canvas canvas, HalftonePaperTone tone, double dpr) {
    final rnd = math.Random(1987);
    const side = tilePixels * 1.0;
    final (Color ink, double lo, double hi) = switch (tone) {
      HalftonePaperTone.light => (const Color(0xFF3A2E22), .035, .085),
      HalftonePaperTone.dark => (const Color(0xFFF3F1EE), .022, .05),
      HalftonePaperTone.black => (const Color(0xFFF3F1EE), .014, .032),
    };
    final paint = Paint()..isAntiAlias = true;
    void wrapped(Offset c, double r) {
      for (final dx in [-side, 0.0, side]) {
        for (final dy in [-side, 0.0, side]) {
          final p = c.translate(dx, dy);
          if (p.dx + r < 0 || p.dy + r < 0 || p.dx - r > side || p.dy - r > side) continue;
          canvas.drawCircle(p, r, paint);
        }
      }
    }

    // Specks of pulp
    for (var i = 0; i < 520; i++) {
      final c = Offset(rnd.nextDouble() * side, rnd.nextDouble() * side);
      final r = (.35 + rnd.nextDouble() * .55) * math.max(1, dpr * .75);
      paint.color = ink.withValues(alpha: lo + rnd.nextDouble() * (hi - lo));
      wrapped(c, r);
    }
    // A few short fibres
    final fibre = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.6, dpr * .35)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final c = Offset(rnd.nextDouble() * side, rnd.nextDouble() * side);
      final a = rnd.nextDouble() * math.pi;
      final l = 3 + rnd.nextDouble() * 6 * dpr;
      fibre.color = ink.withValues(alpha: lo * .8);
      final d = Offset(math.cos(a), math.sin(a)) * l / 2;
      if (c.dx - l < 0 || c.dy - l < 0 || c.dx + l > side || c.dy + l > side) continue;
      canvas.drawLine(c - d, c + d, fibre);
    }
  }

  @visibleForTesting
  static void clear() {
    for (final image in _tiles.values) {
      image.dispose();
    }
    _tiles.clear();
    _generations = 0;
  }
}

/// Lays the paper grain over [child]. One static layer behind a [RepaintBoundary]: it is painted when the theme or the
/// pixel ratio changes, never while the app under it scrolls or animates. It takes no touches and reads as nothing.
class HalftonePaper extends StatelessWidget {
  final bool enabled;
  final Widget child;

  const HalftonePaper({super.key, this.enabled = true, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final h = Theme.of(context).extension<HalftoneColors>();
    if (h == null) return child;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    final tile = HalftonePaperCache.tile(halftonePaperToneOf(h), dpr);
    if (tile == null) return child;
    return Stack(textDirection: TextDirection.ltr, fit: StackFit.passthrough, children: [
      child,
      Positioned.fill(
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              key: const ValueKey('halftone-paper'),
              child: CustomPaint(painter: HalftonePaperPainter(tile, dpr)),
            ),
          ),
        ),
      ),
    ]);
  }
}

class HalftonePaperPainter extends CustomPainter {
  final ui.Image tile;
  final double devicePixelRatio;

  HalftonePaperPainter(this.tile, this.devicePixelRatio);

  /// Paints since the start; tests check scrolling adds none.
  static int debugPaints = 0;

  @override
  void paint(Canvas canvas, Size size) {
    debugPaints++;
    final scale = 1 / devicePixelRatio;
    final matrix = Float64List(16)
      ..[0] = scale
      ..[5] = scale
      ..[10] = 1
      ..[15] = 1;
    canvas.drawRect(Offset.zero & size,
        Paint()..shader = ImageShader(tile, TileMode.repeated, TileMode.repeated, matrix, filterQuality: FilterQuality.none));
  }

  @override
  bool shouldRepaint(covariant HalftonePaperPainter old) =>
      !identical(old.tile, tile) || old.devicePixelRatio != devicePixelRatio;
}

// ---------------------------------------------------------------------------
// Press
// ---------------------------------------------------------------------------

/// Press feedback that never takes the gesture from [child]: while a finger is down the child sinks to [scale] and a
/// small cluster of ink dots gathers under the finger; let go and it springs back (a restrained [HMotion.settle]) as
/// the ink lifts. Still when motion is off. Only ticks while pressed or settling.
class HalftonePress extends StatefulWidget {
  final Widget child;
  final double scale;
  final bool ink;
  final bool enabled;

  const HalftonePress({super.key, required this.child, this.scale = .97, this.ink = true, this.enabled = true});

  @override
  State<HalftonePress> createState() => HalftonePressState();
}

class HalftonePressState extends State<HalftonePress> with SingleTickerProviderStateMixin {
  // Made at once but idle until a press, so a list of rows keeps no ticker running
  late final AnimationController _c = AnimationController(vsync: this, duration: HMotion.short);
  Offset _at = Offset.zero;
  bool _down = false;

  /// Whether a finger is down (tests read it).
  bool get pressed => _down;

  /// 0 at rest, 1 fully pressed (tests read it).
  double get depth => _c.value;

  /// Whether the feedback is moving right now.
  bool get isMoving => _c.isAnimating;

  void _press(PointerDownEvent e) {
    if (!widget.enabled || Halftone.reduceMotion(context)) return;
    _down = true;
    _at = e.localPosition;
    _c.animateTo(1, duration: HMotion.short, curve: HMotion.standard);
  }

  void _release([PointerEvent? _]) {
    if (!_down) return;
    _down = false;
    _c.animateBack(0, duration: HMotion.medium, curve: HMotion.settle);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    // The same tree at rest and pressed, so the child keeps its state (an ink well, a gesture) through the press
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _press,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final v = _c.value.clamp(0.0, 1.2);
          return Transform.scale(
            scale: 1 - (1 - widget.scale) * v,
            child: CustomPaint(
              foregroundPainter: widget.ink ? _SinkPainter(_at, v.clamp(0.0, 1.0), h.ink) : null,
              child: child,
            ),
          );
        },
      ),
    );
  }
}

/// A 3×3 cluster of ink dots that sinks into the paper under the finger: they grow and darken as the press deepens.
class _SinkPainter extends CustomPainter {
  final Offset at;
  final double v;
  final Color ink;

  _SinkPainter(this.at, this.v, this.ink);

  @override
  void paint(Canvas canvas, Size size) {
    if (v <= 0) return;
    final paint = Paint()..color = ink.withValues(alpha: .16 * v);
    for (var i = -1; i <= 1; i++) {
      for (var j = -1; j <= 1; j++) {
        final edge = (i.abs() + j.abs()) / 2;
        final r = (1.9 - edge * .7) * (.6 + .4 * v);
        inkDot(canvas, at + Offset(i * 5.0, j * 5.0) * (.7 + .3 * v), r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SinkPainter old) => old.v != v || old.at != at || old.ink != ink;
}

// ---------------------------------------------------------------------------
// Photo arriving
// ---------------------------------------------------------------------------

/// A photo that just loaded fades up from the plate over [HMotion.medium]. A photo that was already in memory (shown
/// in the same frame it was asked for) and any photo with motion off appear at once, so scrolling back never flashes.
class HalftoneImageFade extends StatefulWidget {
  final bool synchronous;
  final Widget child;

  const HalftoneImageFade({super.key, required this.synchronous, required this.child});

  @override
  State<HalftoneImageFade> createState() => _HalftoneImageFadeState();
}

class _HalftoneImageFadeState extends State<HalftoneImageFade> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: HMotion.medium, value: 1);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.synchronous && !Halftone.reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: CurvedAnimation(parent: _c, curve: HMotion.standard), child: widget.child);
}
