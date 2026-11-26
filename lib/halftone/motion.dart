// Halftone motion primitives, translated from the prototype keyframes:
//   fadeIn  .3s            panel switch
//   rise    .55s, +55ms/i  translateY(14px) -> 0, opacity 0 -> 1
//   shim    1.1s linear    skeleton gradient sweep
//   pop     .5s            scale .6 -> 1.38 -> 1  (cubic-bezier(.3,1.6,.5,1))
//   burst   .5s ease-out   ring scale .4 -> 2.1, opacity .9 -> 0
//   roll    .38s           translateY(70%) -> 0, opacity 0 -> 1
//   flash   1.6s ease-out  background accent 14% -> transparent
//   page    .45s           push from the right, the page below moves -22% and dims to brightness .94
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/texture.dart';
import 'package:quax/halftone/tokens.dart';

// ---------------------------------------------------------------------------
// Page transitions
// ---------------------------------------------------------------------------

const halftonePageTransitions = PageTransitionsTheme(builders: {
  TargetPlatform.android: HalftonePageTransitionsBuilder(),
  TargetPlatform.iOS: HalftonePageTransitionsBuilder(),
  TargetPlatform.linux: HalftonePageTransitionsBuilder(),
  TargetPlatform.macOS: HalftonePageTransitionsBuilder(),
  TargetPlatform.windows: HalftonePageTransitionsBuilder(),
  TargetPlatform.fuchsia: HalftonePageTransitionsBuilder(),
});

const halftoneNoAnimationTransitions = PageTransitionsTheme(builders: {
  TargetPlatform.android: HalftoneNoAnimationTransitionsBuilder(),
  TargetPlatform.iOS: HalftoneNoAnimationTransitionsBuilder(),
  TargetPlatform.linux: HalftoneNoAnimationTransitionsBuilder(),
});

class HalftoneNoAnimationTransitionsBuilder extends PageTransitionsBuilder {
  const HalftoneNoAnimationTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation, Widget child) =>
      child;
}

/// `.page` push: slides in from the right over .45s on the Halftone ease; the page
/// underneath (`.panels.under`) slides to -22% and dims to brightness .94.
class HalftonePageTransitionsBuilder extends PageTransitionsBuilder {
  const HalftonePageTransitionsBuilder();

  @override
  Duration get transitionDuration => HalftoneDurations.page;

  @override
  Duration get reverseTransitionDuration => HalftoneDurations.page;

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    if (route.fullscreenDialog) {
      // Sheets that are routes rise from the bottom like `.sheet`.
      return SlideTransition(
        position: Tween(begin: const Offset(0, 1.04), end: Offset.zero)
            .animate(CurvedAnimation(parent: animation, curve: kHalftoneEase, reverseCurve: kHalftoneEase.flipped)),
        child: child,
      );
    }
    return HalftonePushTransition(animation: animation, secondaryAnimation: secondaryAnimation, child: child);
  }
}

class HalftonePushTransition extends StatelessWidget {
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  const HalftonePushTransition(
      {super.key, required this.animation, required this.secondaryAnimation, required this.child});

  @override
  Widget build(BuildContext context) {
    final incoming = CurvedAnimation(parent: animation, curve: kHalftoneEase, reverseCurve: kHalftoneEase.flipped);
    final under = CurvedAnimation(parent: secondaryAnimation, curve: kHalftoneEase, reverseCurve: kHalftoneEase.flipped);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: Listenable.merge([incoming, under]),
      child: child,
      builder: (context, child) {
        final width = MediaQuery.sizeOf(context).width;
        final dxIn = (1 - incoming.value) * width;
        final dxUnder = -0.22 * width * under.value;
        final dim = 0.06 * under.value; // brightness(.94)
        final moving = incoming.value < 1;
        Widget page = child!;
        if (dim > 0) {
          page = Stack(fit: StackFit.passthrough, children: [
            page,
            Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.black.withValues(alpha: dim)))),
          ]);
        }
        return Transform.translate(
          offset: Offset(dxIn + dxUnder, 0),
          child: moving
              ? DecoratedBox(
                  // `box-shadow:-24px 0 48px rgba(0,0,0,.1)`, only while the page travels
                  decoration: BoxDecoration(boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? .35 : .1),
                        offset: const Offset(-24, 0),
                        blurRadius: 48),
                  ]),
                  child: page,
                )
              : page,
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// fadeIn
// ---------------------------------------------------------------------------

class HFadeIn extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const HFadeIn({super.key, required this.child, this.duration = HalftoneDurations.fadeIn});

  @override
  State<HFadeIn> createState() => _HFadeInState();
}

class _HFadeInState extends State<HFadeIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Halftone.reduceMotion(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: CurvedAnimation(parent: _c, curve: kHalftoneEase), child: widget.child);
}

// ---------------------------------------------------------------------------
// rise (staggered list entrance)
// ---------------------------------------------------------------------------

/// Remembers which rows already rose, so a row recycled by a lazy list or
/// rebuilt by a refresh does not animate twice.
final Set<Object> _risen = <Object>{};

/// `animation: rise .55s var(--ease) both; animation-delay: calc(var(--i)*55ms)`.
///
/// [index] is the row's position: only the first screenful staggers, rows that
/// arrive later by scrolling rise without delay.
class HRise extends StatefulWidget {
  final Widget child;
  final int index;
  final Object? id;
  final Duration step;
  final Duration duration;

  const HRise({
    super.key,
    required this.child,
    this.index = 0,
    this.id,
    this.step = HalftoneDurations.riseStep,
    this.duration = HalftoneDurations.rise,
  });

  /// Lets a test or a "refresh" re-run the entrance.
  static void reset() => _risen.clear();

  @override
  State<HRise> createState() => _HRiseState();
}

class _HRiseState extends State<HRise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);
  bool _started = false;
  // Round 12: a Timer (not Future.delayed), so a row scrolled away before it rises leaves nothing behind
  Timer? _delay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final id = widget.id;
    if (Halftone.reduceMotion(context) || (id != null && _risen.contains(id))) {
      _c.value = 1;
      return;
    }
    if (id != null) _risen.add(id);
    final i = widget.index.clamp(0, 9);
    final delay = widget.step * i;
    if (delay == Duration.zero) {
      _c.forward();
    } else {
      _delay = Timer(delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: kHalftoneEase);
    return AnimatedBuilder(
      animation: a,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: a.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, 14 * (1 - a.value)), child: child),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// shim (skeleton)
// ---------------------------------------------------------------------------

/// `.sk`: three 10px bars (100%, 82%, 56%) with a moving soft/line/soft gradient.
class HShimmer extends StatefulWidget {
  final List<double> widths;
  final double barHeight;

  const HShimmer({super.key, this.widths = const [1, .82, .56], this.barHeight = 10});

  @override
  State<HShimmer> createState() => _HShimmerState();
}

class _HShimmerState extends State<HShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: HalftoneDurations.shim);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!Halftone.reduceMotion(context)) _c.repeat();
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
      builder: (context, _) {
        // background-size:200%; background-position animates 0 -> -200%
        final shift = _c.value * 2;
        final gradient = LinearGradient(
          colors: [h.soft, h.line, h.soft],
          begin: Alignment(-1 + 2 * shift - 2, 0),
          end: Alignment(1 + 2 * shift, 0),
          tileMode: TileMode.repeated,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final w in widget.widths)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: FractionallySizedBox(
                  widthFactor: w,
                  child: SizedBox(height: widget.barHeight, child: DecoratedBox(decoration: BoxDecoration(gradient: gradient))),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// pop + burst (like)
// ---------------------------------------------------------------------------

/// Wraps an icon: when [trigger] changes to true, plays `pop` on the icon and
/// `burst` (an expanding accent ring) behind it.
class HPopBurst extends StatefulWidget {
  final Widget child;
  final bool active;
  final double ringSize;

  const HPopBurst({super.key, required this.child, required this.active, this.ringSize = 20});

  @override
  State<HPopBurst> createState() => _HPopBurstState();
}

class _HPopBurstState extends State<HPopBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: HalftoneDurations.pop, value: 1);

  @override
  void didUpdateWidget(covariant HPopBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active && !Halftone.reduceMotion(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// keyframes pop{0%{scale(.6)}55%{scale(1.38)}100%{scale(1)}}
  static double _pop(double t) {
    final e = kHalftoneOvershoot.transform(t);
    if (e < .55) return .6 + (1.38 - .6) * (e / .55);
    return 1.38 - (1.38 - 1) * ((e - .55) / .45);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Halftone.of(context).accent;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        final burstT = HMotion.standard.transform(t);
        final ring = t < 1
            ? Opacity(
                opacity: (.9 * (1 - burstT)).clamp(0, 1),
                child: Transform.scale(
                  scale: .4 + (2.1 - .4) * burstT,
                  child: Container(
                    width: widget.ringSize,
                    height: widget.ringSize,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: accent, width: 1.5)),
                  ),
                ),
              )
            : null;
        // Round 9: a halftone burst — eight specks fly out with the ring, red squares and ink dots in turn
        final specks = t < 1
            ? IgnorePointer(
                child: CustomPaint(
                  size: Size.square(widget.ringSize),
                  painter: _SpecksPainter(burstT, widget.ringSize, accent, Halftone.of(context).ink),
                ),
              )
            : null;
        return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          ?ring,
          ?specks,
          Transform.scale(scale: t < 1 ? _pop(t) : 1, child: child),
        ]);
      },
    );
  }
}

/// The specks of the like burst: 8 around the heart, flying from 35% to 120% of the ring and shrinking as they go.
class _SpecksPainter extends CustomPainter {
  final double t;
  final double ring;
  final Color accent;
  final Color ink;

  _SpecksPainter(this.t, this.ring, this.accent, this.ink);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final fade = (1 - t).clamp(0.0, 1.0);
    final red = Paint()..color = accent.withValues(alpha: fade);
    final dot = Paint()..color = ink.withValues(alpha: fade * .8);
    for (var k = 0; k < 8; k++) {
      final a = math.pi / 8 + k * math.pi / 4;
      final d = ring * (.35 + .85 * t);
      final p = c + Offset(math.cos(a), math.sin(a)) * d;
      final s = 3.2 * (1 - t * .7);
      if (k.isEven) {
        inkRect(canvas, Rect.fromCenter(center: p, width: s, height: s), red);
      } else {
        inkDot(canvas, p, s * .45, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SpecksPainter old) => old.t != t || old.accent != accent || old.ink != ink;
}

/// `HTick`: a short press-and-land for toggles that are not a heart (save, bookmark): the glyph dips to 80% and lands
/// on the overshoot ease when [active] turns on. Still when motion is off.
class HTick extends StatefulWidget {
  final Widget child;
  final bool active;

  /// Round 10: as the glyph lands, two ink dots and the red square drop from its notch, like a bookmark being folded
  /// into the page.
  final bool drops;

  const HTick({super.key, required this.child, required this.active, this.drops = false});

  @override
  State<HTick> createState() => _HTickState();
}

class _HTickState extends State<HTick> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: HMotion.long, value: 1);

  @override
  void didUpdateWidget(covariant HTick oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active && !Halftone.reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final t = _c.value;
          if (t >= 1) return child!;
          // Down to .8 in the first third, then up past 1 and back on the overshoot curve; drops 3px like a ribbon
          final scale = t < .3 ? 1 - .2 * (t / .3) : .8 + .2 * kHalftoneOvershoot.transform((t - .3) / .7);
          final dy = t < .3 ? -3 * (1 - t / .3) : 0.0;
          final glyph = Transform.translate(offset: Offset(0, dy), child: Transform.scale(scale: scale, child: child));
          if (!widget.drops || t < .3) return glyph;
          final h = Halftone.of(context);
          return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
            glyph,
            IgnorePointer(
              child: CustomPaint(
                key: const ValueKey('htick-drops'),
                size: const Size.square(20),
                painter: _DropsPainter((t - .3) / .7, h.ink, h.accent),
              ),
            ),
          ]);
        },
      );
}

/// Two ink dots and the red square falling from the bottom of a bookmark glyph, fading as they go.
class _DropsPainter extends CustomPainter {
  final double t;
  final Color ink;
  final Color accent;

  _DropsPainter(this.t, this.ink, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1 - t).clamp(0.0, 1.0);
    final fall = HMotion.exit.transform(t.clamp(0.0, 1.0));
    final base = Offset(size.width / 2, size.height * .78);
    for (var k = 0; k < 3; k++) {
      final p = base + Offset((k - 1) * 4.5, 2 + (8 + 3.0 * k) * fall);
      if (k == 1) {
        inkRect(canvas, Rect.fromCenter(center: p, width: 3.4, height: 3.4), Paint()..color = accent.withValues(alpha: fade));
      } else {
        inkDot(canvas, p, HInk.glyphDot, Paint()..color = ink.withValues(alpha: fade * .8));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DropsPainter old) => old.t != t || old.ink != ink || old.accent != accent;
}

// ---------------------------------------------------------------------------
// roll (counter)
// ---------------------------------------------------------------------------

/// `.num.roll`: the new value rolls up from 70% below while fading in.
class HRoll extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const HRoll(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    if (Halftone.reduceMotion(context)) return Text(text, style: style);
    return AnimatedSwitcher(
      duration: HalftoneDurations.roll,
      switchInCurve: kHalftoneEase,
      switchOutCurve: const Threshold(0),
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [?current]),
      transitionBuilder: (child, animation) => ClipRect(
        child: AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) => FractionalTranslation(
            translation: Offset(0, .7 * (1 - animation.value)),
            child: Opacity(opacity: animation.value.clamp(0, 1), child: child),
          ),
        ),
      ),
      child: Text(text, key: ValueKey(text), style: style),
    );
  }
}

// ---------------------------------------------------------------------------
// flash (fresh row)
// ---------------------------------------------------------------------------

class HFlash extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const HFlash({super.key, required this.child, this.enabled = true});

  @override
  State<HFlash> createState() => _HFlashState();
}

class _HFlashState extends State<HFlash> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: HalftoneDurations.flash);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.enabled && !Halftone.reduceMotion(context) && _c.value == 0) {
      _c.forward();
    } else {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Halftone.of(context).accent;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        // Round 12: always the same box (transparent at rest), so the row under the flash keeps its state
        final a = .14 * (1 - HMotion.standard.transform(_c.value));
        return ColoredBox(color: accent.withValues(alpha: a.clamp(0.0, 1.0)), child: child);
      },
    );
  }
}

// ---------------------------------------------------------------------------
// press scale
// ---------------------------------------------------------------------------

/// `:active{transform:scale(.92)}` for avatars, `.96` for buttons, `.93` for the FAB.
class HPressScale extends StatefulWidget {
  final Widget child;
  final double scale;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;

  const HPressScale(
      {super.key, required this.child, this.scale = .92, this.onTap, this.onLongPress, this.semanticLabel});

  @override
  State<HPressScale> createState() => _HPressScaleState();
}

class _HPressScaleState extends State<HPressScale> {
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    // Round 12: the press sinks and ink gathers under the finger (HalftonePress), the same feedback as the rows
    Widget w = HalftonePress(scale: widget.scale, enabled: enabled, child: widget.child);
    if (!enabled) return w;
    w = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: w,
    );
    if (widget.semanticLabel != null) {
      w = Semantics(button: true, label: widget.semanticLabel, child: w);
    }
    return w;
  }
}

/// Helper to compute the large-title progress `--p = clamp(scrollTop/46, 0, 1)`.
double halftoneCollapseProgress(double offset) => math.min(1, math.max(0, offset / 46));
