// Round 11: twenty-odd more small drawings, each tied to something the user does or something that happens, in the
// same language as doodles.dart and motion_art.dart (SVG paths parsed once, dot grids, the one red square, a
// CustomPainter that only repaints while it moves; no new package):
//
//   HalftoneCue            plays a drawing when its `cue` changes (a toggle, a tab, a status), rests on the last frame
//   HSwitchSpark           a settings switch: dots spray out of the knob when turned on, gather back when turned off
//   HRadioPulse            a radio: a square ring of dots opens around the mark when it is chosen
//   HalftoneThemeWipe      light/dark change: the old page colour leaves as a dot screen shrinking along the diagonal
//   HalftoneLineSpacingPreview  line spacing setting: three dotted lines slide to the new spacing
//   HalftoneNavTrail       bottom bar: a dot trail runs from the old tab to the new one behind the red indicator
//   HalftoneTabLanding     text tabs (saved): three dots drop onto the new underline
//   HalftoneUnfold         "show more" on a long post: a row of dots unfolds where the button was
//   HalftoneRefreshDone    pull to refresh finished: a check is drawn on the plate, read out as "Refreshed"
//   HalftonePollBar        poll results: each bar fills with a halftone front
//   HTranslateMark         translation done: dots orbit the icon and settle as a red square
//   HalftoneStageOpen      image viewer opened: the stage comes up through a dissolving dot screen
//   HalftoneTapPulse       image viewer double tap: a ring of dots opens at the finger
//   HalftonePageDots       image viewer page change: the red square slides along a row of dots
//   HalftoneSnackArt       toasts: copied, saved, error, imported, exported, muted — each its own drawing
//   HShareArc              share link button: dots arc out of the icon
//   HalftoneSavedEmptyArt  nothing saved: dots fall into a bookmark, the red square lands in its notch
//   HalftoneFrameDraw      no subscriptions: the frame draws itself round the icon, dots settle in the corners
//   HalftoneAvatarReveal   profile header: the avatar is printed in by a dot screen rolling down it
//
// Every one plays a few times at most, then rests on its last frame, and none keeps a ticker in a list row. With
// "remove animations" (system) or "disable animations" (QuaX) they show the last frame and never start a ticker. They
// are hidden from screen readers; states that matter (refreshed, copied, saved, failed) are said by the text next to
// them or by a live region.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:quax/halftone/doodles.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/halftone/tokens.dart';

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.square
  ..strokeJoin = StrokeJoin.miter;

Paint _fill(Color c) => Paint()..color = c;

double _c01(double v) => v.clamp(0.0, 1.0);

/// 0 → 1 over [from, to] of t, on the Halftone ease.
double _span(double t, double from, double to) => kHalftoneEase.transform(_c01((t - from) / (to - from)));

/// The first [f] of [path], for drawing a line as it is made.
Path _partial(Path path, double f) {
  final out = Path();
  if (f <= 0) return out;
  for (final PathMetric m in path.computeMetrics()) {
    out.addPath(m.extractPath(0, m.length * _c01(f)), Offset.zero);
  }
  return out;
}

// ---------------------------------------------------------------------------
// Cue: plays when something changes
// ---------------------------------------------------------------------------

/// A [HalftoneDoodle] that plays each time [cue] changes after it is first shown (or once on mount when [playOnMount]).
/// Before the first change it shows the last frame, so a resting state is drawn as the end of the animation. Tests find
/// it by `ValueKey('r11-$id')`.
class HalftoneCue extends StatefulWidget {
  final String id;
  final Object? cue;
  final bool playOnMount;
  final Size size;
  final Size viewBox;
  final Duration duration;
  final int loops;
  final DoodlePaint paint;

  const HalftoneCue({
    super.key,
    required this.id,
    required this.size,
    required this.viewBox,
    required this.paint,
    this.cue,
    this.playOnMount = false,
    this.duration = const Duration(milliseconds: 700),
    this.loops = 1,
  });

  @override
  State<HalftoneCue> createState() => HalftoneCueState();
}

class HalftoneCueState extends State<HalftoneCue> {
  int _gen = 0;
  Object? _last;

  @override
  void initState() {
    super.initState();
    _last = widget.cue;
  }

  /// How many times the drawing was started by a change.
  int get plays => _gen;

  @override
  void didUpdateWidget(covariant HalftoneCue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cue != _last) {
      _last = widget.cue;
      _gen++;
    }
  }

  /// Plays again without a change (a tap).
  void fire() => setState(() => _gen++);

  @override
  Widget build(BuildContext context) => KeyedSubtree(
        key: ValueKey('r11-${widget.id}'),
        child: HalftoneDoodle(
          key: ValueKey(_gen),
          size: widget.size,
          viewBox: widget.viewBox,
          duration: widget.duration,
          loops: widget.loops,
          play: widget.playOnMount || _gen > 0,
          paint: widget.paint,
        ),
      );
}

// ---------------------------------------------------------------------------
// 1 Switch spark
// ---------------------------------------------------------------------------

/// Laid over a 44×24 switch. Turned on: six dots spray out of the right knob in red and fade; turned off: six ink dots
/// gather into the left knob. Nothing is drawn at rest.
class HSwitchSpark extends StatelessWidget {
  final bool value;

  const HSwitchSpark({super.key, required this.value});

  @override
  Widget build(BuildContext context) => HalftoneCue(
        id: 'switch-spark',
        cue: value,
        size: const Size(44, 24),
        viewBox: const Size(44, 24),
        duration: const Duration(milliseconds: 520),
        paint: (canvas, size, t, h) {
          if (t >= 1) return;
          final center = value ? const Offset(33, 12) : const Offset(11, 12);
          for (var i = 0; i < 6; i++) {
            final a = -math.pi / 2 + i * math.pi / 5 * (value ? 1 : -1) - (value ? 0 : math.pi);
            final p = value ? _span(t, 0, 1) : 1 - _span(t, 0, 1);
            final d = 9 + 12 * p;
            final r = value ? 2.2 * (1 - t) : 2.2 * t;
            final c = center + Offset(math.cos(a) * d, math.sin(a) * d);
            if (r > .1) canvas.drawCircle(c, r, _fill(value ? h.accent : h.ink));
          }
        },
      );
}

// ---------------------------------------------------------------------------
// 2 Radio pulse
// ---------------------------------------------------------------------------

/// Laid over a 20×20 radio mark: a square ring of eight dots opens out of it and fades when it is chosen.
class HRadioPulse extends StatelessWidget {
  final bool selected;

  const HRadioPulse({super.key, required this.selected});

  @override
  Widget build(BuildContext context) => HalftoneCue(
        id: 'radio-pulse',
        cue: selected,
        size: const Size(20, 20),
        viewBox: const Size(20, 20),
        duration: const Duration(milliseconds: 480),
        paint: (canvas, size, t, h) {
          if (!selected || t >= 1) return;
          final e = _span(t, 0, 1);
          final half = 10.5 + 3.5 * e;
          final dot = _fill(h.accent.withValues(alpha: 1 - t));
          for (var i = 0; i < 8; i++) {
            final dx = const [-1, 0, 1, 1, 1, 0, -1, -1][i], dy = const [-1, -1, -1, 0, 1, 1, 1, 0][i];
            canvas.drawRect(Rect.fromCenter(center: Offset(10 + dx * half, 10 + dy * half), width: 2.4, height: 2.4), dot);
          }
        },
      );
}

// ---------------------------------------------------------------------------
// 3 Theme wipe
// ---------------------------------------------------------------------------

/// Wraps the app. When the theme turns light or dark, the old page colour stays on top as a screen of dots that shrink
/// away along the diagonal, uncovering the new one. Touches pass through; gone once it has played.
class HalftoneThemeWipe extends StatefulWidget {
  final Widget child;

  const HalftoneThemeWipe({super.key, required this.child});

  @override
  State<HalftoneThemeWipe> createState() => HalftoneThemeWipeState();
}

class HalftoneThemeWipeState extends State<HalftoneThemeWipe> {
  Brightness? _brightness;
  final Map<Brightness, Color> _settled = {};
  Color? _oldBg;
  int _gen = 0;
  Timer? _done;

  /// Whether the wipe is on screen.
  bool get isWiping => _oldBg != null;

  static const _duration = Duration(milliseconds: 650);

  static final _planes = {HalftoneColors.light.bg, HalftoneColors.dark.bg, HalftoneColors.trueBlack.bg};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = Theme.of(context);
    final bg = theme.extension<HalftoneColors>()?.bg ?? theme.scaffoldBackgroundColor;
    final before = _brightness;
    _brightness = theme.brightness;
    // The theme cross-fades, so only a plane colour (not one halfway between) counts as the page colour
    if (_planes.contains(bg)) _settled[theme.brightness] = bg;
    if (before == null || before == theme.brightness) return;
    if (Halftone.reduceMotion(context)) return;
    _oldBg = _settled[before] ?? (before == Brightness.dark ? HalftoneColors.dark.bg : HalftoneColors.light.bg);
    _gen++;
    _done?.cancel();
    _done = Timer(_duration + const Duration(milliseconds: 80), () {
      if (mounted) setState(() => _oldBg = null);
    });
  }

  @override
  void dispose() {
    _done?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final old = _oldBg;
    // The app stays the first child whether or not a wipe is showing, so it is never rebuilt from scratch
    return Stack(textDirection: TextDirection.ltr, fit: StackFit.passthrough, children: [
      widget.child,
      if (old != null)
      Positioned.fill(
        child: IgnorePointer(
          child: LayoutBuilder(
            builder: (context, c) => HalftoneCue(
              id: 'theme-wipe',
              key: ValueKey(_gen),
              playOnMount: true,
              size: c.biggest,
              viewBox: c.biggest,
              duration: _duration,
              paint: (canvas, size, t, h) {
                if (t >= 1) return;
                const step = 16.0;
                final diag = size.width + size.height;
                final dot = _fill(old);
                for (var y = 0.0; y < size.height + step; y += step) {
                  for (var x = 0.0; x < size.width + step; x += step) {
                    final local = _c01((t * 1.6) - (x + y) / diag * .6);
                    final r = step * .75 * (1 - kHalftoneEase.transform(local));
                    if (r > .2) canvas.drawRect(Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r * 2), dot);
                  }
                }
              },
            ),
          ),
        ),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// 4 Line spacing preview
// ---------------------------------------------------------------------------

/// Under the line spacing setting: three lines of dots, as a post would wrap, that slide to the chosen spacing.
class HalftoneLineSpacingPreview extends StatefulWidget {
  final String prefKey;

  const HalftoneLineSpacingPreview({super.key, required this.prefKey});

  static double gapOf(String? spacing) => switch (spacing) { 'compact' => 7, 'relaxed' => 15, _ => 11 };

  @override
  State<HalftoneLineSpacingPreview> createState() => _HalftoneLineSpacingPreviewState();
}

class _HalftoneLineSpacingPreviewState extends State<HalftoneLineSpacingPreview> {
  String? _value;
  double _from = 11;
  double _to = 11;

  void _onNotify() {
    if (!mounted) return;
    final v = _read();
    if (v == _value) return;
    setState(() {
      _from = _to;
      _to = HalftoneLineSpacingPreview.gapOf(v);
      _value = v;
    });
  }

  String? _read() {
    try {
      return PrefService.of(context, listen: false).get<String>(widget.prefKey);
    } catch (_) {
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    PrefService.of(context, listen: false).addKeyListener(widget.prefKey, _onNotify);
    if (_value == null) {
      _value = _read();
      _from = _to = HalftoneLineSpacingPreview.gapOf(_value);
    }
  }

  @override
  void deactivate() {
    PrefService.of(context, listen: false).removeKeyListener(widget.prefKey, _onNotify);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final from = _from, to = _to;
    return Padding(
      padding: const EdgeInsets.fromLTRB(56, 0, 16, 12),
      child: HalftoneCue(
        id: 'line-spacing',
        cue: _value,
        size: const Size(220, 48),
        viewBox: const Size(220, 48),
        duration: const Duration(milliseconds: 420),
        paint: (canvas, size, t, h) {
          final gap = from + (to - from) * kHalftoneEase.transform(t);
          const widths = [200.0, 176.0, 120.0];
          for (var row = 0; row < 3; row++) {
            final y = 6 + row * (4 + gap);
            for (var x = 2.0; x < widths[row]; x += 6) {
              canvas.drawCircle(Offset(x, y), 1.6, _fill(h.mute));
            }
          }
          canvas.drawRect(Rect.fromLTWH(124, 6 + 2 * (4 + gap) - 3, 6, 6), _fill(h.accent));
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5 Bottom bar trail
// ---------------------------------------------------------------------------

/// Above the bottom bar: when the tab changes, a row of dots runs from the old tab to the new one and fades behind the
/// sliding red indicator.
class HalftoneNavTrail extends StatefulWidget {
  final int index;
  final int count;

  const HalftoneNavTrail({super.key, required this.index, required this.count});

  @override
  State<HalftoneNavTrail> createState() => _HalftoneNavTrailState();
}

class _HalftoneNavTrailState extends State<HalftoneNavTrail> {
  late int _from = widget.index;
  late int _to = widget.index;

  @override
  void didUpdateWidget(covariant HalftoneNavTrail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _to) {
      _from = _to;
      _to = widget.index;
    }
  }

  @override
  Widget build(BuildContext context) {
    final from = _from, to = _to, count = math.max(1, widget.count);
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth.isFinite ? c.maxWidth : 360.0;
      return HalftoneCue(
        id: 'nav-trail',
        cue: to,
        size: Size(w, 6),
        viewBox: Size(w, 6),
        duration: const Duration(milliseconds: 520),
        paint: (canvas, size, t, h) {
          if (t >= 1 || from == to) return;
          final cell = size.width / count;
          final a = cell * (from + .5), b = cell * (to + .5);
          final head = kHalftoneSpring.transform(t);
          final n = ((b - a).abs() / 9).floor();
          for (var i = 0; i <= n; i++) {
            final f = n == 0 ? 1.0 : i / n;
            if (f > head) break;
            final age = _c01((head - f) * 2.2);
            final r = 1.6 * (1 - age);
            if (r > .15) canvas.drawCircle(Offset(a + (b - a) * f, 4), r, _fill(h.ink.withValues(alpha: .7)));
          }
        },
      );
    });
  }
}

// ---------------------------------------------------------------------------
// 6 Text tab landing
// ---------------------------------------------------------------------------

/// Over the underline of the chosen text tab: three dots drop onto it and bounce out.
class HalftoneTabLanding extends StatelessWidget {
  final Object? value;
  final double width;

  const HalftoneTabLanding({super.key, required this.value, required this.width});

  @override
  Widget build(BuildContext context) => HalftoneCue(
        id: 'tab-landing',
        cue: value,
        size: Size(width, 14),
        viewBox: Size(width, 14),
        duration: const Duration(milliseconds: 560),
        paint: (canvas, size, t, h) {
          if (t >= 1) return;
          for (var i = 0; i < 3; i++) {
            final start = i * .12;
            final fall = _span(t, start, start + .45);
            final out = _c01((t - .6) / .4);
            final x = size.width / 2 + (i - 1) * 7.0;
            final y = 2 + 9 * fall;
            final r = 1.8 * (1 - out);
            if (fall > 0 && r > .1) canvas.drawCircle(Offset(x, y), r, _fill(i == 1 ? h.accent : h.ink));
          }
        },
      );
}

// ---------------------------------------------------------------------------
// 7 Unfold (show more)
// ---------------------------------------------------------------------------

/// Where "show more" was: a row of dots unfolds down the line and fades, telling the eye the text just opened.
class HalftoneUnfold extends StatelessWidget {
  const HalftoneUnfold({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth.isFinite ? math.min(c.maxWidth, 320.0) : 240.0;
        return HalftoneCue(
          id: 'unfold',
          playOnMount: true,
          size: Size(w, 8),
          viewBox: Size(w, 8),
          duration: const Duration(milliseconds: 600),
          paint: (canvas, size, t, h) {
            if (t >= 1) return;
            final n = (size.width / 8).floor();
            for (var i = 0; i < n; i++) {
              final f = i / n;
              final grow = _span(t, f * .5, f * .5 + .25);
              final fade = _c01((t - .55) / .45);
              final r = 1.6 * grow * (1 - fade);
              if (r > .1) canvas.drawCircle(Offset(4 + i * 8.0, 4), r, _fill(i == 0 ? h.accent : h.mute));
            }
          },
        );
      });
}

// ---------------------------------------------------------------------------
// 8 Refresh done
// ---------------------------------------------------------------------------

/// The plate shown for a moment when a pull to refresh finishes: a check drawn in red, a dot row, "Refreshed".
class HalftoneRefreshDone extends StatelessWidget {
  const HalftoneRefreshDone({super.key});

  static const _check = 'M4 12.5l5 5L20 6.5';

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final s = HalftoneStrings.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      label: s.refreshed,
      child: ExcludeSemantics(
        child: Container(
          key: const ValueKey('halftone-refresh-done'),
          padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
          decoration: BoxDecoration(color: h.bg, border: Border.all(color: h.ink, width: 1.5)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            HalftoneCue(
              id: 'refresh-done',
              playOnMount: true,
              size: const Size.square(16),
              viewBox: const Size(24, 24),
              duration: const Duration(milliseconds: 520),
              paint: (canvas, size, t, h) {
                canvas.drawPath(_partial(svgPath(_check), _span(t, 0, .8)), _stroke(h.accent, 3));
                for (var i = 0; i < 3; i++) {
                  final p = _c01((t - .55 - i * .1) / .25);
                  if (p > 0) canvas.drawCircle(Offset(15 + i * 3.5, 21), 1.2 * p, _fill(h.ink));
                }
              },
            ),
            const SizedBox(width: 7),
            Text(s.refreshed.toUpperCase(), style: HalftoneType.label(h.ink, size: 10.5)),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 9 Poll bar
// ---------------------------------------------------------------------------

/// The fill of a poll choice: grows to its share with a halftone front (three columns of shrinking dots) that stays.
class HalftonePollBar extends StatelessWidget {
  final double value;
  final Color fill;
  final Color track;

  const HalftonePollBar({super.key, required this.value, required this.fill, required this.track});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final size = Size(c.maxWidth.isFinite ? c.maxWidth : 300, c.maxHeight.isFinite ? c.maxHeight : 40);
        final v = _c01(value);
        return HalftoneCue(
          id: 'poll-bar',
          playOnMount: true,
          size: size,
          viewBox: size,
          duration: const Duration(milliseconds: 750),
          paint: (canvas, size, t, h) {
            canvas.clipRect(Offset.zero & size);
            canvas.drawRect(Offset.zero & size, _fill(track));
            final w = size.width * v * kHalftoneEase.transform(t);
            if (w <= 0) return;
            canvas.drawRect(Rect.fromLTWH(0, 0, w, size.height), _fill(fill));
            // Halftone front: dots of the fill colour past the edge, smaller the further out
            for (var col = 0; col < 3; col++) {
              final x = w + 3 + col * 6.0;
              if (x > size.width - 1) break;
              final r = 2.2 - col * .65;
              for (var y = 3.0; y < size.height; y += 6) {
                canvas.drawCircle(Offset(x, y), r, _fill(fill));
              }
            }
          },
        );
      });
}

// ---------------------------------------------------------------------------
// 10 Translate mark
// ---------------------------------------------------------------------------

/// Laid over the translate icon: when a translation arrives, four dots orbit the icon and settle as a small red square
/// in its corner, which stays while the translation shows.
class HTranslateMark extends StatelessWidget {
  final bool translated;
  final double size;

  /// Plays when shown (a translation that just arrived); otherwise rests with the red square.
  final bool play;

  const HTranslateMark({super.key, required this.translated, this.size = 20, this.play = false});

  @override
  Widget build(BuildContext context) => HalftoneCue(
        id: 'translate-mark',
        cue: translated,
        playOnMount: play,
        size: Size.square(size),
        viewBox: const Size(24, 24),
        duration: const Duration(milliseconds: 700),
        paint: (canvas, size, t, h) {
          if (!translated) return;
          final orbit = _span(t, 0, .7);
          for (var i = 0; i < 4; i++) {
            final a = orbit * math.pi * 2 + i * math.pi / 2;
            final d = 13 * (1 - _span(t, .45, .85));
            final r = 1.6 * (1 - _span(t, .6, .9));
            if (r > .1) canvas.drawCircle(Offset(12 + math.cos(a) * d, 12 + math.sin(a) * d), r, _fill(h.ink));
          }
          final land = kHalftoneOvershoot.transform(_c01((t - .7) / .3));
          if (land > 0) canvas.drawRect(Rect.fromLTWH(20, 20 - 4 * (1 - land), 5, 5), _fill(h.accent));
        },
      );
}

// ---------------------------------------------------------------------------
// 11 Image viewer opening
// ---------------------------------------------------------------------------

/// Over the image viewer when it opens: a screen of dark dots, from the middle outwards, shrinks away.
class HalftoneStageOpen extends StatelessWidget {
  final Color stage;

  const HalftoneStageOpen({super.key, required this.stage});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: LayoutBuilder(builder: (context, c) {
          final size = c.biggest;
          return HalftoneCue(
            id: 'stage-open',
            playOnMount: true,
            size: size,
            viewBox: size,
            duration: const Duration(milliseconds: 560),
            paint: (canvas, size, t, h) {
              if (t >= 1) return;
              const step = 18.0;
              final center = size.center(Offset.zero);
              final far = center.distance;
              final dot = _fill(stage);
              for (var y = step / 2; y < size.height; y += step) {
                for (var x = step / 2; x < size.width; x += step) {
                  final d = (Offset(x, y) - center).distance / (far == 0 ? 1 : far);
                  final local = _c01(t * 1.7 - d * .7);
                  final r = step * .74 * (1 - kHalftoneEase.transform(local));
                  if (r > .2) canvas.drawCircle(Offset(x, y), r, dot);
                }
              }
            },
          );
        }),
      );
}

// ---------------------------------------------------------------------------
// 12 Double-tap pulse
// ---------------------------------------------------------------------------

/// A ring of twelve dots opening out of the point of a double tap in the image viewer, with the red square at its
/// centre fading. 64×64, centred on the finger.
class HalftoneTapPulse extends StatelessWidget {
  final bool zoomIn;

  const HalftoneTapPulse({super.key, this.zoomIn = true});

  static const double size = 64;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: HalftoneCue(
          id: 'tap-pulse',
          playOnMount: true,
          size: const Size.square(size),
          viewBox: const Size.square(size),
          duration: const Duration(milliseconds: 520),
          paint: (canvas, size, t, h) {
            if (t >= 1) return;
            final e = _span(t, 0, 1);
            final d = zoomIn ? 6 + 24 * e : 30 - 22 * e;
            const ink = Color(0xFFF3F1EE);
            for (var i = 0; i < 12; i++) {
              final a = i * math.pi / 6;
              canvas.drawCircle(Offset(32 + math.cos(a) * d, 32 + math.sin(a) * d), 2.2 * (1 - t), _fill(ink));
            }
            canvas.drawRect(Rect.fromCenter(center: const Offset(32, 32), width: 6, height: 6),
                _fill(h.accent.withValues(alpha: 1 - t)));
          },
        ),
      );
}

// ---------------------------------------------------------------------------
// 13 Image viewer page dots
// ---------------------------------------------------------------------------

/// A row of dots under several pictures; the red square slides to the one on screen.
class HalftonePageDots extends StatefulWidget {
  final int index;
  final int count;

  const HalftonePageDots({super.key, required this.index, required this.count});

  @override
  State<HalftonePageDots> createState() => _HalftonePageDotsState();
}

class _HalftonePageDotsState extends State<HalftonePageDots> {
  late int _from = widget.index;
  late int _to = widget.index;

  @override
  void didUpdateWidget(covariant HalftonePageDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _to) {
      _from = _to;
      _to = widget.index;
    }
  }

  @override
  Widget build(BuildContext context) {
    final from = _from, to = _to, n = widget.count;
    final w = 12.0 * n;
    return ExcludeSemantics(
      child: HalftoneCue(
        id: 'page-dots',
        cue: to,
        size: Size(w, 12),
        viewBox: Size(w, 12),
        duration: const Duration(milliseconds: 420),
        paint: (canvas, size, t, h) {
          const ink = Color(0xFFF3F1EE);
          for (var i = 0; i < n; i++) {
            canvas.drawCircle(Offset(6 + 12.0 * i, 6), 1.8, _fill(ink.withValues(alpha: .55)));
          }
          final x = 6 + 12.0 * (from + (to - from) * kHalftoneSpring.transform(t));
          final stretch = 1 + 1.2 * math.sin(math.pi * t);
          canvas.drawRect(Rect.fromCenter(center: Offset(x, 6), width: 6 * stretch, height: 6), _fill(h.accent));
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 14–19 Toast drawings
// ---------------------------------------------------------------------------

enum HalftoneSnackKind { copied, saved, error, imported, exported, muted }

/// The drawing at the start of a toast. Drawn in the toast's text colour with the red square; plays once.
class HalftoneSnackArt extends StatelessWidget {
  final HalftoneSnackKind kind;

  const HalftoneSnackArt(this.kind, {super.key});

  static const _sheet = 'M8 8h11v13H8z';
  static const _back = 'M5 17V4h10';
  static const _check = 'M10.5 15l2.5 2.5 4.5-5';
  static const _tray = 'M4 15v5h16v-5';
  static const _arrowDown = 'M12 3v10M8 9l4 4 4-4';
  static const _arrowUp = 'M12 15V4M8 8l4-4 4 4';
  static const _box = 'M4 10v10h16V10';
  static const _speaker = 'M4 9h4l5-4v14l-5-4H4z';
  static const _slash = 'M15 9l6 6';

  @override
  Widget build(BuildContext context) {
    final ink = DefaultTextStyle.of(context).style.color ?? Halftone.of(context).bg;
    final accent = Halftone.of(context).accent;
    return ExcludeSemantics(
      child: HalftoneCue(
        id: 'snack-${kind.name}',
        playOnMount: true,
        size: const Size.square(22),
        viewBox: const Size(24, 24),
        duration: Duration(milliseconds: kind == HalftoneSnackKind.error ? 640 : 820),
        paint: (canvas, size, t, h) => _paint(canvas, t, ink, accent),
      ),
    );
  }

  void _paint(Canvas canvas, double t, Color ink, Color accent) {
    final line = _stroke(ink, 1.8);
    switch (kind) {
      case HalftoneSnackKind.copied:
        canvas.drawPath(svgPath(_back), line);
        final slide = _span(t, 0, .45);
        canvas.save();
        canvas.translate(-3 * (1 - slide), -3 * (1 - slide));
        canvas.drawPath(svgPath(_sheet), line);
        canvas.restore();
        canvas.drawPath(_partial(svgPath(_check), _span(t, .45, .9)), _stroke(accent, 2.2));
      case HalftoneSnackKind.saved:
        canvas.drawPath(svgPath(_tray), line);
        final drop = _span(t, 0, .55);
        canvas.save();
        canvas.translate(0, -5 * (1 - drop));
        canvas.drawPath(svgPath(_arrowDown), _stroke(ink.withValues(alpha: _c01(drop * 2)), 1.8));
        canvas.restore();
        final land = kHalftoneOvershoot.transform(_c01((t - .55) / .45));
        if (land > 0) canvas.drawRect(Rect.fromLTWH(9.5, 16 - 2 * (1 - land), 5, 3), _fill(accent));
      case HalftoneSnackKind.error:
        final shake = math.sin(t * math.pi * 6) * 3 * (1 - t);
        canvas.drawRect(Rect.fromLTWH(7 + shake, 5, 10, 10), _fill(accent));
        for (var i = 0; i < 3; i++) {
          final f = _span(t, .25 + i * .12, .7 + i * .1);
          if (f > 0) canvas.drawCircle(Offset(8.0 + i * 4, 17 + 4 * f), 1.3, _fill(ink.withValues(alpha: 1 - f * .4)));
        }
      case HalftoneSnackKind.imported:
        canvas.drawPath(svgPath(_box), line);
        for (var i = 0; i < 6; i++) {
          final col = i % 3, row = i ~/ 3;
          final start = i * .09;
          final f = kHalftoneOvershoot.transform(_c01((t - start) / .35));
          if (f <= 0) continue;
          final y = (17.5 - row * 4) - 12 * (1 - f);
          final c = Offset(8.0 + col * 4, y);
          if (i == 5) {
            canvas.drawRect(Rect.fromCenter(center: c, width: 3, height: 3), _fill(accent));
          } else {
            canvas.drawCircle(c, 1.3, _fill(ink));
          }
        }
      case HalftoneSnackKind.exported:
        canvas.drawPath(svgPath(_box), line);
        final rise = _span(t, 0, .6);
        canvas.save();
        canvas.translate(0, 4 * (1 - rise));
        canvas.drawPath(svgPath(_arrowUp), _stroke(ink, 1.8));
        canvas.restore();
        for (var i = 0; i < 3; i++) {
          final f = _c01((t - .3 - i * .12) / .3);
          if (f > 0 && f < 1) canvas.drawCircle(Offset(12, 18 - i * 2.5), 1.2 * (1 - f), _fill(ink));
        }
        final land = kHalftoneOvershoot.transform(_c01((t - .65) / .35));
        if (land > 0) canvas.drawRect(Rect.fromLTWH(10, 1 - 2 * (1 - land), 4, 2.5), _fill(accent));
      case HalftoneSnackKind.muted:
        canvas.drawPath(svgPath(_speaker), _stroke(ink, 1.6));
        for (var i = 0; i < 3; i++) {
          final out = _span(t, i * .1, .5 + i * .1);
          final r = 1.4 * (1 - out);
          if (r > .1) canvas.drawCircle(Offset(16.0 + i * 3, 12), r, _fill(ink));
        }
        canvas.drawPath(_partial(svgPath(_slash), _span(t, .5, .9)), _stroke(accent, 2.2));
        canvas.drawPath(_partial(svgPath('M21 9l-6 6'), _span(t, .6, 1)), _stroke(accent, 2.2));
    }
  }
}

/// The content of a toast with its drawing: the drawing, then the message (still a plain [Text], so it is read out and
/// found as before).
class HalftoneSnackContent extends StatelessWidget {
  final HalftoneSnackKind kind;
  final String message;

  const HalftoneSnackContent(this.kind, this.message, {super.key});

  @override
  Widget build(BuildContext context) => Row(children: [
        HalftoneSnackArt(kind),
        const SizedBox(width: 12),
        Flexible(child: Text(message, style: const TextStyle(height: 1.4))),
      ]);
}

/// A toast with a drawing.
SnackBar halftoneSnackBar(HalftoneSnackKind kind, String message, {Duration? duration, SnackBarAction? action}) =>
    SnackBar(
      content: HalftoneSnackContent(kind, message),
      duration: duration ?? const Duration(milliseconds: 4000),
      action: action,
    );

// ---------------------------------------------------------------------------
// 20 Share arc
// ---------------------------------------------------------------------------

/// Laid over a share icon: on each tap, three dots arc up and out to the right and fade.
class HShareArc extends StatelessWidget {
  final int taps;
  final double size;

  const HShareArc({super.key, required this.taps, this.size = 24});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: HalftoneCue(
          id: 'share-arc',
          cue: taps,
          size: Size.square(size),
          viewBox: const Size(24, 24),
          duration: const Duration(milliseconds: 560),
          paint: (canvas, size, t, h) {
            if (t >= 1 || taps == 0) return;
            for (var i = 0; i < 3; i++) {
              final f = _span(t, i * .1, .7 + i * .1);
              final a = math.pi * (1.05 - .55 * f);
              final c = Offset(6 + 16 * f, 18 - 18 * math.sin(a.abs() - math.pi / 2 + .6) * f);
              final r = (i == 2 ? 2.2 : 1.6) * (1 - _c01((t - .55) / .45));
              if (r <= .1) continue;
              if (i == 2) {
                canvas.drawRect(Rect.fromCenter(center: c, width: r * 2, height: r * 2), _fill(h.accent));
              } else {
                canvas.drawCircle(c, r, _fill(h.ink));
              }
            }
          },
        ),
      );
}

/// A share icon button that plays [HShareArc] when pressed.
class HShareArcButton extends StatefulWidget {
  final Widget icon;
  final VoidCallback onPressed;
  final String? tooltip;

  const HShareArcButton({super.key, required this.icon, required this.onPressed, this.tooltip});

  @override
  State<HShareArcButton> createState() => _HShareArcButtonState();
}

class _HShareArcButtonState extends State<HShareArcButton> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: widget.tooltip,
        icon: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          widget.icon,
          Positioned(left: 0, top: 0, right: 0, bottom: 0, child: HShareArc(taps: _taps)),
        ]),
        onPressed: () {
          setState(() => _taps++);
          widget.onPressed();
        },
      );
}

// ---------------------------------------------------------------------------
// 21 Saved: empty
// ---------------------------------------------------------------------------

/// Nothing saved yet: a bookmark in a hairline frame; dots fall into it and the red square lands in its notch. Two
/// passes, then still.
class HalftoneSavedEmptyArt extends StatelessWidget {
  final double width;

  const HalftoneSavedEmptyArt({super.key, this.width = 112});

  static const _bookmark = 'M46 14h28v52L60 56 46 66z';
  static const _frame = 'M8.5 4.5h103v67h-103z';

  @override
  Widget build(BuildContext context) => HalftoneCue(
        id: 'saved-empty',
        playOnMount: true,
        loops: 2,
        size: Size(width, width * 76 / 120),
        viewBox: const Size(120, 76),
        duration: const Duration(milliseconds: 1500),
        paint: (canvas, size, t, h) {
          canvas.drawPath(svgPath(_frame), _stroke(h.line, 1));
          canvas.drawPath(svgPath(_bookmark), _stroke(h.ink, 2));
          for (var i = 0; i < 5; i++) {
            final start = i * .1;
            final f = _span(t, start, start + .4);
            final x = 51.0 + (i % 3) * 9;
            final y = 2 + 40 * f;
            final r = 1.8 * (1 - _c01((t - start - .4) / .2));
            if (f > 0 && r > .1) canvas.drawCircle(Offset(x, y), r, _fill(h.mute));
          }
          final land = kHalftoneOvershoot.transform(_c01((t - .6) / .4));
          if (land > 0) canvas.drawRect(Rect.fromLTWH(56, 42 - 20 * (1 - land), 8, 8), _fill(h.accent));
        },
      );
}

// ---------------------------------------------------------------------------
// 22 Subscriptions: the frame draws itself
// ---------------------------------------------------------------------------

/// The 56×56 frame of the empty subscriptions mark, drawn round [child] as it appears, a dot settling in each corner.
class HalftoneFrameDraw extends StatelessWidget {
  final Widget child;
  final double size;

  const HalftoneFrameDraw({super.key, required this.child, this.size = 56});

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: HalftoneCue(
              id: 'frame-draw',
              playOnMount: true,
              size: Size.square(size),
              viewBox: const Size(56, 56),
              duration: const Duration(milliseconds: 900),
              paint: (canvas, size, t, h) {
                final frame = Path()..addRect(const Rect.fromLTWH(.75, .75, 54.5, 54.5));
                canvas.drawPath(_partial(frame, _span(t, 0, .7)), _stroke(h.ink, 1.5));
                const corners = [Offset(-4, -4), Offset(60, -4), Offset(60, 60), Offset(-4, 60)];
                for (var i = 0; i < 4; i++) {
                  final p = kHalftoneOvershoot.transform(_c01((t - .55 - i * .08) / .3));
                  if (p <= 0) continue;
                  if (i == 2) {
                    canvas.drawRect(Rect.fromCenter(center: corners[i], width: 4 * p, height: 4 * p), _fill(h.accent));
                  } else {
                    canvas.drawCircle(corners[i], 1.6 * p, _fill(h.mute));
                  }
                }
              },
            ),
          ),
          child,
        ]),
      );
}

// ---------------------------------------------------------------------------
// 23 Profile avatar reveal
// ---------------------------------------------------------------------------

/// The profile picture is printed in: a screen of page-coloured dots over it rolls down and away, row by row, the red
/// square riding the edge. Plays once when the profile opens.
class HalftoneAvatarReveal extends StatelessWidget {
  final double size;
  final Widget child;

  const HalftoneAvatarReveal({super.key, required this.size, required this.child});

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Stack(children: [
          Positioned.fill(child: child),
          Positioned.fill(
            child: IgnorePointer(
              child: HalftoneCue(
                id: 'avatar-reveal',
                playOnMount: true,
                size: Size.square(size),
                viewBox: const Size(90, 90),
                duration: const Duration(milliseconds: 800),
                paint: (canvas, size, t, h) {
                  if (t >= 1) return;
                  const step = 9.0;
                  final edge = -10 + 110 * kHalftoneEase.transform(t);
                  for (var y = step / 2; y < 90; y += step) {
                    final local = _c01((edge - y) / 30);
                    final r = step * .72 * (1 - local);
                    if (r <= .2) continue;
                    for (var x = step / 2; x < 90; x += step) {
                      canvas.drawCircle(Offset(x, y), r, _fill(h.bg));
                    }
                  }
                  if (edge > 0 && edge < 90) canvas.drawRect(Rect.fromLTWH(82, edge - 4, 8, 8), _fill(h.accent));
                },
              ),
            ),
          ),
        ]),
      );
}
