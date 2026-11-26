// Round 10: more small drawings in the Halftone language, in the same way as doodles.dart (SVG paths parsed once by
// the icon path reader, dot grids, a CustomPainter that only repaints while it moves; no SVG package):
//
//   HalftoneDotLoader    loading in video, Spaces and translation: five dots with a scan running across, the head a red square
//   HalftoneDotRing      a ring of 12 dots: filled up to a progress value (Space recording download), or a red square
//                        running round it while waiting (the Space play button)
//   HalftoneSearchArt    search with no results: a magnifier sweeps a dot screen, enlarging what it passes, finds
//                        nothing, wobbles, and the red square drops on the rule
//   HalftoneListEnd      the end of a feed: two hairlines meet in a row of shrinking dots and the red square lands
//   HalftoneSpaceWave    a live Space: columns of dots rising and falling like a voice
//   HDrawCheck           following an account: a check is drawn over the icon in red, with three dots, then clears
//
// The loaders loop only while something is loading and are gone once it has loaded; every other drawing plays a few
// times and rests on its last frame. With animations off they stand still. They are hidden from screen readers unless
// they carry the state themselves (the loaders say "Loading", the ring its percentage).
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/doodles.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/halftone/texture.dart';
import 'package:quax/halftone/tokens.dart';

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.square;

Paint _fill(Color c) => Paint()..color = c;

double _c01(double v) => v.clamp(0.0, 1.0);

double _span(double t, double from, double to) => kHalftoneEase.transform(_c01((t - from) / (to - from)));

/// A looping controller for the loaders: runs while mounted, stands still when motion is off.
mixin _LoopingTicker<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  Duration get period;
  late final AnimationController loop = AnimationController(vsync: this, duration: period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Halftone.reduceMotion(context)) {
      loop.stop();
      loop.value = .5;
    } else if (!loop.isAnimating) {
      loop.repeat();
    }
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Dot loader
// ---------------------------------------------------------------------------

/// Five dots in a row; a scan runs across them, swelling each dot it passes, and the dot under the scan turns into the
/// red square. Loops while loading. [color] is the dots' ink (white over a video), the square is always the accent.
class HalftoneDotLoader extends StatefulWidget {
  final double width;
  final Color? color;

  /// Read out as "Loading"; turn off when the place already says so.
  final bool announce;

  const HalftoneDotLoader({super.key, this.width = 44, this.color, this.announce = true});

  @override
  State<HalftoneDotLoader> createState() => HalftoneDotLoaderState();
}

class HalftoneDotLoaderState extends State<HalftoneDotLoader>
    with SingleTickerProviderStateMixin, _LoopingTicker<HalftoneDotLoader> {
  @override
  Duration get period => HMotion.loop;

  bool get isMoving => loop.isAnimating;

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final w = widget.width;
    Widget art = RepaintBoundary(
      child: SizedBox(
        width: w,
        height: w * 12 / 44,
        child: CustomPaint(painter: _ScanPainter(loop, widget.color ?? h.ink, h.accent)),
      ),
    );
    art = ExcludeSemantics(child: art);
    if (!widget.announce) return art;
    return Semantics(container: true, label: HalftoneStrings.of(context).loading, liveRegion: true, child: art);
  }
}

class _ScanPainter extends CustomPainter {
  final Animation<double> t;
  final Color ink;
  final Color accent;

  _ScanPainter(this.t, this.ink, this.accent) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 44;
    canvas.scale(s);
    // The scan travels from just before the first dot to just after the last
    final head = -1 + 6 * kHalftoneEase.transform(t.value);
    final dot = _fill(ink);
    for (var i = 0; i < 5; i++) {
      final d = (i - head).abs();
      final swell = _c01(1 - d / 1.6);
      final c = Offset(6 + 8.0 * i, 6);
      if (d < .5) {
        final side = 5.5 + 2 * swell;
        inkRect(canvas, Rect.fromCenter(center: c, width: side, height: side), _fill(accent));
      } else {
        inkDot(canvas, c, 1.4 + 1.6 * swell, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ScanPainter old) => old.ink != ink || old.accent != accent;
}

// ---------------------------------------------------------------------------
// Dot ring
// ---------------------------------------------------------------------------

/// A ring of 12 dots. With a [value], the dots fill in [color] up to it, the rest in [trackColor]. Without one, a red
/// square runs round the ring with a fading tail of dots, looping while waiting.
class HalftoneDotRing extends StatefulWidget {
  final double? value;
  final double size;
  final Color? color;
  final Color? trackColor;
  final String? semanticsLabel;
  final String? semanticsValue;

  const HalftoneDotRing({
    super.key,
    this.value,
    this.size = 30,
    this.color,
    this.trackColor,
    this.semanticsLabel,
    this.semanticsValue,
  });

  @override
  State<HalftoneDotRing> createState() => HalftoneDotRingState();
}

class HalftoneDotRingState extends State<HalftoneDotRing>
    with SingleTickerProviderStateMixin, _LoopingTicker<HalftoneDotRing> {
  @override
  Duration get period => HMotion.loop;

  bool get isMoving => loop.isAnimating;

  @override
  void didUpdateWidget(covariant HalftoneDotRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A determinate ring does not need the ticker
    if (widget.value != null) {
      loop.stop();
    } else if (!loop.isAnimating && !Halftone.reduceMotion(context)) {
      loop.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.value != null) loop.stop();
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Semantics(
      container: true,
      label: widget.semanticsLabel ?? (widget.value == null ? HalftoneStrings.of(context).loading : null),
      value: widget.semanticsValue,
      liveRegion: widget.value == null,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox.square(
            dimension: widget.size,
            child: CustomPaint(
              painter: _RingPainter(
                t: loop,
                value: widget.value,
                color: widget.color ?? h.accent,
                track: widget.trackColor ?? h.line,
                accent: h.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final Animation<double> t;
  final double? value;
  final Color color;
  final Color track;
  final Color accent;

  _RingPainter({required this.t, required this.value, required this.color, required this.track, required this.accent})
      : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    const n = 12;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - size.shortestSide * .09;
    final dotR = size.shortestSide * .065;
    Offset at(int i) {
      final a = -math.pi / 2 + 2 * math.pi * i / n;
      return c + Offset(math.cos(a), math.sin(a)) * r;
    }

    final v = value;
    if (v != null) {
      final lit = (v.clamp(0.0, 1.0) * n);
      for (var i = 0; i < n; i++) {
        final on = _c01(lit - i);
        inkDot(canvas, at(i), dotR * (1 + .25 * on), _fill(Color.lerp(track, color, on)!));
      }
      return;
    }
    final head = t.value * n;
    for (var i = 0; i < n; i++) {
      // distance behind the head, wrapping round
      final behind = (head - i) % n;
      if (behind < .5 || behind > n - .5) {
        final side = dotR * 3;
        inkRect(canvas, Rect.fromCenter(center: at(i), width: side, height: side), _fill(accent));
      } else {
        final k = _c01(1 - behind / 6);
        inkDot(canvas, at(i), dotR * (.6 + .6 * k), _fill(Color.lerp(track, color, k)!));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.color != color || old.track != track || old.accent != accent;
}

// ---------------------------------------------------------------------------
// Search, nothing found
// ---------------------------------------------------------------------------

const _handle = 'M0 0l9 9';
const _rule = 'M8 78h104';

/// A magnifier sweeps a dot screen from left to right and back, the dots under its glass drawn larger, finds nothing,
/// wobbles, and the red square drops onto the rule. Plays twice, then rests with the glass in the middle.
class HalftoneSearchArt extends StatelessWidget {
  final double width;

  const HalftoneSearchArt({super.key, this.width = 112});

  static void paintFrame(Canvas canvas, Size size, double t, HalftoneColors h) {
    canvas.drawPath(svgPath(_rule), _stroke(h.ink, 2));
    // the lens: 30 → 90 → 60 over the first 60% (60 − 30·cos(1.5πs)), then a wobble that dies out
    final sweep = _c01(t / .6);
    final cx = 60 - 30 * math.cos(math.pi * sweep * 1.5);
    final wobble = t < .6 ? 0.0 : math.sin(_c01((t - .6) / .25) * math.pi * 3) * (1 - _c01((t - .6) / .25)) * .22;
    const cy = 34.0;
    final center = Offset(cx, cy);
    const glass = 15.0;
    // the dot screen: 12 × 4, tone rising to the right
    final dot = _fill(h.mute.withValues(alpha: .55));
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 12; col++) {
        final p = Offset(16 + col * 8.0, 22 + row * 8.0);
        final base = .6 + 1.2 * (col / 11);
        final inside = (p - center).distance < glass - 2;
        inkDot(canvas, p, inside ? base * 1.8 : base, inside ? _fill(h.ink) : dot);
      }
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(wobble);
    inkDot(canvas, Offset.zero, glass, _stroke(h.ink, 2));
    canvas.translate(glass * .72, glass * .72);
    canvas.drawPath(svgPath(_handle), _stroke(h.ink, 3.2));
    canvas.restore();
    // nothing found: the square drops on the rule at the end of each pass
    final drop = kHalftoneOvershoot.transform(_c01((t - .78) / .22));
    if (drop > 0) {
      inkRect(canvas, Rect.fromLTWH(96, 77 - 9 - 16 * (1 - drop), 9, 9), _fill(h.accent.withValues(alpha: _c01(drop * 3))));
    }
  }

  @override
  Widget build(BuildContext context) => HalftoneDoodle(
        size: Size(width, width * 88 / 120),
        viewBox: const Size(120, 88),
        loops: 2,
        duration: HMotion.ambient,
        paint: paintFrame,
      );
}

// ---------------------------------------------------------------------------
// End of the list
// ---------------------------------------------------------------------------

/// The end of a feed: two hairlines draw in from the edges and meet in a row of dots shrinking toward the middle, where
/// the red square lands; a mono "No more posts" under it. Plays once.
class HalftoneListEnd extends StatelessWidget {
  const HalftoneListEnd({super.key});

  static void paintFrame(Canvas canvas, Size size, double t, HalftoneColors h) {
    final mid = size.width / 2;
    final y = size.height / 2;
    final reach = _span(t, 0, .55);
    final gap = 46.0;
    final line = _stroke(h.line, 1);
    canvas.drawLine(Offset(24, y), Offset(24 + (mid - gap - 24) * reach, y), line);
    canvas.drawLine(Offset(size.width - 24, y), Offset(size.width - 24 - (mid - gap - 24) * reach, y), line);
    // 3 dots each side, shrinking toward the middle, appearing after the lines
    for (var k = 0; k < 3; k++) {
      final show = _span(t, .35 + .08 * k, .55 + .08 * k);
      if (show <= 0) continue;
      final r = (2.2 - .55 * k) * show;
      final dx = gap - 8 - 11.0 * k;
      final p = _fill(h.mute);
      inkDot(canvas, Offset(mid - dx - 4, y), r, p);
      inkDot(canvas, Offset(mid + dx + 4, y), r, p);
    }
    final drop = kHalftoneOvershoot.transform(_c01((t - .62) / .38));
    if (drop > 0) {
      const side = 8.0;
      inkRect(canvas, 
          Rect.fromCenter(center: Offset(mid, y - 14 * (1 - drop)), width: side, height: side),
          _fill(h.accent.withValues(alpha: _c01(drop * 3))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final text = HalftoneStrings.of(context).noMorePosts;
    return Semantics(
      container: true,
      label: text,
      child: ExcludeSemantics(
        child: Padding(
          key: const ValueKey('halftone-list-end'),
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth.isFinite ? c.maxWidth : 360.0;
              return HalftoneDoodle(
                size: Size(w, 24),
                viewBox: Size(w, 24),
                duration: HMotion.loop,
                paint: paintFrame,
              );
            }),
            const SizedBox(height: 8),
            Text(text.toUpperCase(), style: HalftoneType.label(h.mute, size: 10.5)),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Live Space
// ---------------------------------------------------------------------------

/// Six columns of up to three dots rising and falling like a voice, beside the red square of a live Space. Three
/// loops, then it rests mid-word.
class HalftoneSpaceWave extends StatelessWidget {
  final double height;
  final Color? color;

  const HalftoneSpaceWave({super.key, this.height = 11, this.color});

  @override
  Widget build(BuildContext context) {
    final ink = color;
    return HalftoneDoodle(
      key: const ValueKey('halftone-space-wave'),
      size: Size(height * 24 / 11, height),
      viewBox: const Size(24, 11),
      duration: HMotion.loop,
      loops: 3,
      paint: (canvas, size, t, h) {
        final dot = _fill(ink ?? h.accent);
        for (var col = 0; col < 6; col++) {
          final level = .5 + .5 * math.sin(2 * math.pi * 2 * t + col * 1.1) * math.cos(math.pi * t + col * .4);
          final lit = 1 + (level * 2.99).floor();
          for (var row = 0; row < 3; row++) {
            final on = row < lit;
            final y = 9.5 - row * 4.0;
            inkDot(canvas, Offset(2 + col * 4.0, y), on ? 1.5 : .6, on ? dot : _fill((ink ?? h.accent).withValues(alpha: .3)));
          }
        }
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Follow
// ---------------------------------------------------------------------------

const _check = 'M5 12.5l4.5 4.5L19 7.5';

/// Wraps the follow icon: when [active] turns on, a red check is drawn over it, three dots pop off its long stroke,
/// and it clears, leaving the icon of the new state. Nothing when motion is off.
class HDrawCheck extends StatefulWidget {
  final Widget child;
  final bool active;
  final double size;

  const HDrawCheck({super.key, required this.child, required this.active, this.size = 24});

  @override
  State<HDrawCheck> createState() => HDrawCheckState();
}

class HDrawCheckState extends State<HDrawCheck> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: HMotion.extraLong, value: 1);

  bool get isMoving => _c.isAnimating;

  @override
  void didUpdateWidget(covariant HDrawCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active && !Halftone.reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        // Round 12: the same tree at rest, so the button under the check keeps its state; the painter draws nothing
        return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          Opacity(opacity: t >= 1 ? 1 : _c01((t - .55) / .3), child: child),
          IgnorePointer(
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: t >= 1 ? null : _CheckPainter(t, h.accent, h.ink),
            ),
          ),
        ]);
      },
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double t;
  final Color accent;
  final Color ink;

  _CheckPainter(this.t, this.accent, this.ink);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final draw = _span(t, 0, .45);
    final fade = 1 - _c01((t - .6) / .4);
    final path = svgPath(_check);
    final PathMetric m = path.computeMetrics().first;
    final part = m.extractPath(0, m.length * draw);
    canvas.drawPath(
        part,
        Paint()
          ..color = accent.withValues(alpha: fade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.square
          ..strokeJoin = StrokeJoin.miter);
    // three dots pop off the end of the long stroke
    final pop = _c01((t - .4) / .5);
    if (pop > 0 && pop < 1) {
      for (var k = 0; k < 3; k++) {
        final a = -math.pi / 2 + (k - 1) * .7;
        final p = const Offset(19, 7.5) + Offset(math.cos(a), math.sin(a)) * (2 + 6 * pop);
        inkDot(canvas, p, HInk.glyphDot * (1 - pop), Paint()..color = (k == 1 ? accent : ink).withValues(alpha: 1 - pop));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) => old.t != t || old.accent != accent || old.ink != ink;
}
