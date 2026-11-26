// Round 9: small animated drawings in the Halftone language — halftone dots, hairlines, 2px ink rules and the one
// red square. Each is a set of SVG paths (parsed once by the same reader as the Lucide icons) and dot grids, drawn by a
// CustomPainter that only repaints while it moves:
//
//   HalftoneEmptyArt     empty lists: a dot screen drifting in a hairline frame, the red square hopping on a rule
//   HalftoneOfflineArt   no connection: a mast tries three signal arcs, they drop out, the red square says no
//   HalftoneGlitchArt    any other error: a dot screen whose rows slip sideways like a misregistered print
//   HalftoneMark         the drawer and the about row: a 4×4 dot screen fills along the diagonal, the red square lands
//   HalftoneLogoReveal   onboarding: the logo comes up through a dissolving dot screen
//   HalftoneLiftArrow    "back to top": the arrow lifts twice and leaves a dot behind
//   HalftoneRefreshDots  pull to refresh, see refresh.dart
//
// Every drawing plays a few times and then rests on its last frame, so nothing keeps repainting on a page that is just
// being read, and none lives inside a list row. With "remove animations" (system) or "disable animations" (QuaX) they
// show that last frame and never start a ticker. They are decorative: screen readers skip them unless given a label.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/icons.dart' show parseSvgPath;
import 'package:quax/halftone/texture.dart';
import 'package:quax/halftone/tokens.dart';

typedef DoodlePaint = void Function(Canvas canvas, Size size, double t, HalftoneColors h);

final Map<String, Path> _paths = {};

/// An SVG path, parsed once.
Path svgPath(String d) => _paths.putIfAbsent(d, () => parseSvgPath(d));

/// Plays [paint] from t = 0 to 1, [loops] times, then rests at t = 1. Still at t = 1 when motion is off or [play] is
/// false. The drawing is laid out in a [viewBox] and scaled to [size].
class HalftoneDoodle extends StatefulWidget {
  final Size size;
  final Size viewBox;
  final Duration duration;
  final int loops;
  final bool play;
  final Duration delay;
  final DoodlePaint paint;
  final String? semanticLabel;

  const HalftoneDoodle({
    super.key,
    required this.size,
    required this.viewBox,
    required this.paint,
    this.duration = HalftoneDurations.doodleLoop,
    this.loops = 1,
    this.play = true,
    this.delay = Duration.zero,
    this.semanticLabel,
  });

  @override
  State<HalftoneDoodle> createState() => HalftoneDoodleState();
}

class HalftoneDoodleState extends State<HalftoneDoodle> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration)
    ..addStatusListener(_onStatus);
  int _played = 0;
  bool _started = false;
  Timer? _delayTimer;

  /// Whether the drawing is moving right now (tests and the performance checks read it).
  bool get isMoving => _c.isAnimating;

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _played++;
    if (_played < widget.loops && mounted && !Halftone.reduceMotion(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = Halftone.reduceMotion(context) || !widget.play;
    if (still) {
      _c.stop();
      _c.value = 1;
      return;
    }
    if (_started) return;
    _started = true;
    if (widget.delay == Duration.zero) {
      _c.forward(from: 0);
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted && !Halftone.reduceMotion(context)) _c.forward(from: 0);
      });
    }
  }

  /// Plays the drawing again from the start (a tap on an empty state, a pill shown again).
  void replay() {
    if (Halftone.reduceMotion(context)) return;
    _played = widget.loops - 1;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    Widget w = RepaintBoundary(
      child: SizedBox.fromSize(
        size: widget.size,
        child: CustomPaint(painter: _DoodlePainter(_c, widget.paint, h, widget.viewBox)),
      ),
    );
    final label = widget.semanticLabel;
    return label == null ? ExcludeSemantics(child: w) : Semantics(image: true, label: label, child: ExcludeSemantics(child: w));
  }
}

class _DoodlePainter extends CustomPainter {
  final Animation<double> t;
  final DoodlePaint draw;
  final HalftoneColors h;
  final Size viewBox;

  _DoodlePainter(this.t, this.draw, this.h, this.viewBox) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / viewBox.width, size.height / viewBox.height);
    canvas.save();
    canvas.translate((size.width - viewBox.width * s) / 2, (size.height - viewBox.height * s) / 2);
    canvas.scale(s);
    draw(canvas, viewBox, t.value, h);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DoodlePainter old) => old.draw != draw || old.h != h || old.viewBox != viewBox;
}

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.square;

Paint _fill(Color c) => Paint()..color = c;

double _clamp01(double v) => v.clamp(0.0, 1.0);

/// 0 → 1 over [from, to] of t, on the Halftone ease.
double _span(double t, double from, double to) => kHalftoneEase.transform(_clamp01((t - from) / (to - from)));

// ---------------------------------------------------------------------------
// Empty
// ---------------------------------------------------------------------------

const _emptyFrame = 'M8.5 4.5h103v47h-103z';
const _emptyRule = 'M8 78h104';

/// A hairline frame holding a dot screen whose tones drift diagonally, and the red square hopping twice on an ink rule
/// below it: there is nothing here, only the square. Three loops, then it rests on the rule.
class HalftoneEmptyArt extends StatelessWidget {
  final double width;
  final int loops;

  const HalftoneEmptyArt({super.key, this.width = 120, this.loops = 3});

  static void paintFrame(Canvas canvas, Size size, double t, HalftoneColors h) {
    canvas.drawPath(svgPath(_emptyFrame), _stroke(h.line, 1));
    // 12 × 5 dots, 8px apart; the tone wave travels one full turn per loop, so t = 0 and t = 1 match
    final dot = _fill(h.mute.withValues(alpha: .45));
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col < 12; col++) {
        final wave = .5 + .5 * math.cos(2 * math.pi * t - (col * .42 + row * .3));
        final r = .5 + 2.1 * wave * (col + row + 2) / 17;
        inkDot(canvas, Offset(16 + col * 8.0, 12 + row * 8.0), r, dot);
      }
    }
    canvas.drawPath(svgPath(_emptyRule), _stroke(h.ink, 2));
    // Two hops per loop, staying below the frame; squashed a little where it lands
    final hop = (math.sin(2 * math.pi * t * 2)).abs();
    final lift = 12 * hop;
    final squash = hop < .12 ? (1 - hop / .12) * .14 : 0.0;
    final w = 12 * (1 + squash), hgt = 12 * (1 - squash);
    inkRect(canvas, Rect.fromLTWH(60 - w / 2, 77 - hgt - lift, w, hgt), _fill(h.accent));
  }

  @override
  Widget build(BuildContext context) => HalftoneDoodle(
        size: Size(width, width * 88 / 120),
        viewBox: const Size(120, 88),
        loops: loops,
        paint: paintFrame,
      );
}

// ---------------------------------------------------------------------------
// Offline
// ---------------------------------------------------------------------------

const _mast = 'M60 78V46';
const _base = 'M40 78h40';
const _arcs = [
  'M51.34 41A10 10 0 0 1 68.66 41',
  'M44.41 37A18 18 0 0 1 75.59 37',
  'M37.48 33A26 26 0 0 1 82.52 33',
];

/// A mast tries its three signal arcs one after the other, they drop out and fall as dots, and the red square pops up
/// beside it. Two attempts, then it rests on the failed state.
class HalftoneOfflineArt extends StatelessWidget {
  final double width;

  const HalftoneOfflineArt({super.key, this.width = 120});

  static void paintFrame(Canvas canvas, Size size, double t, HalftoneColors h) {
    canvas.drawPath(svgPath(_base), _stroke(h.ink, 2));
    canvas.drawPath(svgPath(_mast), _stroke(h.ink, 2));
    inkRect(canvas, Rect.fromCenter(center: const Offset(60, 46), width: 5, height: 5), _fill(h.ink));
    final dropped = _span(t, .55, .7);
    for (var k = 0; k < _arcs.length; k++) {
      final lit = _span(t, .08 + .14 * k, .2 + .14 * k);
      // Lit in ink while trying, then back to a muted hairline once the attempt fails
      final color = Color.lerp(h.mute.withValues(alpha: .45), h.ink, lit * (1 - dropped))!;
      canvas.drawPath(svgPath(_arcs[k]), _stroke(color, 1.75));
    }
    // The lost signal falls as dots and fades on the way down
    if (t > .55 && t < 1) {
      final fall = _clamp01((t - .55) / .45);
      final dot = _fill(h.mute.withValues(alpha: 1 - fall));
      for (var k = 0; k < 3; k++) {
        final x = 46.0 + k * 14;
        inkDot(canvas, Offset(x, 30 + k * 4 + 44 * HMotion.exit.transform(fall)), HInk.dot, dot);
      }
    }
    // The red square: no signal
    final pop = t < .7 ? 0.0 : kHalftoneOvershoot.transform(_clamp01((t - .7) / .2));
    if (pop > 0) {
      final side = 12 * pop;
      final c = const Offset(80, 58);
      inkRect(canvas, Rect.fromCenter(center: c, width: side, height: side), _fill(h.accent));
      if (pop > .6) {
        // the slash of "off", in the plane's own ink
        final s = side / 2 - 3;
        canvas.drawLine(c + Offset(-s, s), c + Offset(s, -s), _stroke(h.accentInk, 1.6));
      }
    }
  }

  @override
  Widget build(BuildContext context) => HalftoneDoodle(
        size: Size(width, width * 88 / 120),
        viewBox: const Size(120, 88),
        loops: 2,
        paint: paintFrame,
      );
}

// ---------------------------------------------------------------------------
// Glitch (other errors)
// ---------------------------------------------------------------------------

/// A dot screen whose rows slip sideways and snap back, like a print out of register, with the red square misplaced
/// and put back. Two loops.
class HalftoneGlitchArt extends StatelessWidget {
  final double width;

  const HalftoneGlitchArt({super.key, this.width = 120});

  static void paintFrame(Canvas canvas, Size size, double t, HalftoneColors h) {
    canvas.drawPath(svgPath(_emptyRule), _stroke(h.ink, 2));
    final dot = _fill(h.ink);
    // Slips at 20-45% of the loop and snaps back by 60%
    final slip = math.sin(math.pi * _clamp01((t - .2) / .4));
    for (var row = 0; row < 7; row++) {
      final dx = (row.isOdd ? 1 : -1) * slip * (4 + (row % 3) * 3);
      for (var col = 0; col < 11; col++) {
        final r = .4 + 2.2 * (col / 10) * (1 - (row - 3).abs() / 4.5);
        if (r <= .45) continue;
        inkDot(canvas, Offset(20 + col * 8.0 + dx, 14 + row * 8.0), r, dot);
      }
    }
    final sq = Offset(98 + 6 * slip, 62 - 10 * slip);
    inkRect(canvas, Rect.fromCenter(center: sq, width: 10, height: 10), _fill(h.accent));
  }

  @override
  Widget build(BuildContext context) => HalftoneDoodle(
        size: Size(width, width * 88 / 120),
        viewBox: const Size(120, 88),
        loops: 2,
        duration: HMotion.loop,
        paint: paintFrame,
      );
}

// ---------------------------------------------------------------------------
// Mark
// ---------------------------------------------------------------------------

/// The Halftone mark: a 4×4 dot screen growing in tone toward the bottom right, filled in along the diagonal, the last
/// cell taken by the red square dropping in. Plays once.
class HalftoneMark extends StatelessWidget {
  final double size;
  final Duration delay;

  const HalftoneMark({super.key, this.size = 32, this.delay = Duration.zero});

  static void paintFrame(Canvas canvas, Size size, double t, HalftoneColors h) {
    final dot = _fill(h.ink);
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 4; j++) {
        if (i == 3 && j == 3) continue;
        final start = (i + j) / 6 * .5;
        final grow = kHalftoneOvershoot.transform(_clamp01((t - start) / .3));
        final r = (1.3 + 2.4 * (i + j) / 6) * grow;
        if (r > 0) inkDot(canvas, Offset(5 + 10.0 * i, 5 + 10.0 * j), r, dot);
      }
    }
    final drop = kHalftoneOvershoot.transform(_clamp01((t - .6) / .4));
    if (drop > 0) {
      inkRect(canvas, Rect.fromLTWH(31, 31 - 18 * (1 - drop), 8, 8), _fill(h.accent.withValues(alpha: _clamp01(drop * 3))));
    }
  }

  @override
  Widget build(BuildContext context) => HalftoneDoodle(
        size: Size.square(size),
        viewBox: const Size(40, 40),
        duration: HMotion.loop,
        delay: delay,
        paint: paintFrame,
      );
}

// ---------------------------------------------------------------------------
// Logo reveal (onboarding)
// ---------------------------------------------------------------------------

/// Shows [child] through a screen of dots in the page colour that shrink away along the diagonal. Plays once; shows the
/// child plainly when motion is off or [play] is false.
class HalftoneLogoReveal extends StatelessWidget {
  final Widget child;
  final bool play;

  const HalftoneLogoReveal({super.key, required this.child, this.play = true});

  @override
  Widget build(BuildContext context) {
    if (!play || Halftone.reduceMotion(context)) return child;
    return Stack(fit: StackFit.passthrough, children: [
      child,
      Positioned.fill(
        child: LayoutBuilder(
          builder: (context, c) => HalftoneDoodle(
            size: c.biggest,
            viewBox: c.biggest,
            duration: HMotion.extraLong,
            paint: (canvas, size, t, h) {
              const n = 8;
              final cell = size.width / n;
              final cover = _fill(h.bg);
              for (var i = 0; i < n; i++) {
                for (var j = 0; j < n; j++) {
                  final start = (i + j) / (2 * n - 2) * .55;
                  final k = 1 - kHalftoneEase.transform(_clamp01((t - start) / .45));
                  if (k <= 0) continue;
                  inkDot(canvas, Offset(cell * (i + .5), cell * (j + .5)), cell * .72 * k, cover);
                }
              }
            },
          ),
        ),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Back to top
// ---------------------------------------------------------------------------

const _arrowUp = 'M12 19V5M5 12l7-7 7 7';

/// The arrow of "back to top": lifts twice when it shows up, leaving a fading dot under it, then rests.
class HalftoneLiftArrow extends StatelessWidget {
  final double size;
  final Color color;

  const HalftoneLiftArrow({super.key, this.size = 15, required this.color});

  @override
  Widget build(BuildContext context) => HalftoneDoodle(
        size: Size.square(size),
        viewBox: const Size(24, 24),
        duration: HMotion.long,
        loops: 2,
        paint: (canvas, size, t, h) {
          final lift = math.sin(math.pi * t);
          canvas.save();
          canvas.translate(0, -3.5 * lift);
          canvas.drawPath(
              svgPath(_arrowUp),
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.25
                ..strokeCap = StrokeCap.round
                ..strokeJoin = StrokeJoin.round);
          canvas.restore();
          if (lift > .05) inkDot(canvas, const Offset(12, 22.5), HInk.dotSmall * lift, _fill(color.withValues(alpha: lift)));
        },
      );
}
