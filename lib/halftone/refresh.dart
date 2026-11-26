// Round 9: pull to refresh in Halftone. Keeps Flutter's RefreshIndicator for the gesture (same thresholds, same
// `show()`, same accessibility), drops its round Material spinner and draws a halftone tag instead:
//
//   pulling     a row of 9 × 2 dots fills in from the left as far as you pull, label "Pull to refresh"
//   armed       every dot is in, the middle one turns into the red square, label "Release to refresh"
//   refreshing  the dots swell in a wave and the red square runs along them, label "Refreshing"
//   done        the tag shrinks away in .3s
//
// The tag only exists while a pull or a refresh is going on, so an idle list never repaints for it. With animations
// off the dots stand still (full row, red square in the middle) and the label still says what is happening.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/doodles.dart' show svgPath;
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/motion_art_r11.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/halftone/texture.dart';
import 'package:quax/halftone/tokens.dart';

enum HalftoneRefreshPhase { pulling, armed, refreshing }

class HalftoneRefresh extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;
  final ScrollNotificationPredicate notificationPredicate;

  /// Where the tag sits below the top of the list.
  final double edgeOffset;

  const HalftoneRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.notificationPredicate = defaultScrollNotificationPredicate,
    this.edgeOffset = 0,
  });

  @override
  State<HalftoneRefresh> createState() => HalftoneRefreshState();
}

class HalftoneRefreshState extends State<HalftoneRefresh> with TickerProviderStateMixin {
  final GlobalKey<RefreshIndicatorState> _indicator = GlobalKey<RefreshIndicatorState>();
  final ValueNotifier<double> _pull = ValueNotifier(0);
  RefreshIndicatorStatus? _status;

  /// Runs the wave while refreshing.
  late final AnimationController _wave = AnimationController(vsync: this, duration: HMotion.loop);

  /// Shrinks the tag away once the refresh is over: 1 = shown, 0 = gone.
  late final AnimationController _settle =
      AnimationController(vsync: this, duration: HalftoneDurations.refreshSettle, value: 0);

  RefreshIndicatorStatus? get status => _status;

  /// Round 11: the "Refreshed" plate with its drawn check, shown for a moment after a refresh finishes.
  bool _done = false;
  Timer? _doneTimer;

  /// Whether the "Refreshed" plate is showing.
  bool get showsDone => _done;

  /// The phase the tag shows, or null when it is not shown.
  HalftoneRefreshPhase? get phase => switch (_status) {
        RefreshIndicatorStatus.drag => HalftoneRefreshPhase.pulling,
        RefreshIndicatorStatus.armed => HalftoneRefreshPhase.armed,
        RefreshIndicatorStatus.snap || RefreshIndicatorStatus.refresh => HalftoneRefreshPhase.refreshing,
        _ => null,
      };

  /// Shows the refresh as if pulled, and runs [HalftoneRefresh.onRefresh]. Same as [RefreshIndicatorState.show].
  Future<void> show({bool atTop = true}) => _indicator.currentState?.show(atTop: atTop) ?? Future.value();

  void _onStatus(RefreshIndicatorStatus? status) {
    if (!mounted) return;
    final before = _status;
    setState(() => _status = status);
    final reduce = Halftone.reduceMotion(context);
    switch (status) {
      case RefreshIndicatorStatus.drag:
        if (before == null) _pull.value = 0;
        _settle.value = 1;
      case RefreshIndicatorStatus.armed:
        if (before == RefreshIndicatorStatus.drag) unawaited(HalftoneHaptics.selection());
        _settle.value = 1;
      case RefreshIndicatorStatus.snap:
      case RefreshIndicatorStatus.refresh:
        _settle.value = 1;
        _pull.value = math.max(_pull.value, _armDistance);
        if (!reduce && !_wave.isAnimating) _wave.repeat();
      case RefreshIndicatorStatus.done:
      case RefreshIndicatorStatus.canceled:
      case null:
        if (status == RefreshIndicatorStatus.done &&
            (before == RefreshIndicatorStatus.refresh || before == RefreshIndicatorStatus.snap)) {
          _done = true;
          _doneTimer?.cancel();
          _doneTimer = Timer(HMotion.hold, () {
            if (mounted) setState(() => _done = false);
          });
        }
        _wave.stop();
        if (reduce) {
          _settle.value = 0;
        } else if (_settle.value > 0) {
          _settle.reverse();
        }
    }
  }

  double _height = 600;

  /// How far to pull before letting go refreshes, as RefreshIndicator counts it: a quarter of the list's height,
  /// divided by its drag limit of 1.5.
  double get _armDistance => _height * .25 / 1.5;

  bool _onScroll(ScrollNotification n) {
    if (!widget.notificationPredicate(n)) return false;
    final pulling = _status == RefreshIndicatorStatus.drag || _status == RefreshIndicatorStatus.armed || _status == null;
    if (!pulling) return false;
    if (n is OverscrollNotification && n.overscroll < 0 && n.dragDetails != null) {
      _pull.value += -n.overscroll;
    } else if (n is ScrollUpdateNotification && n.metrics.pixels < n.metrics.minScrollExtent) {
      // Bouncing physics pull past the top instead of reporting overscroll
      _pull.value = n.metrics.minScrollExtent - n.metrics.pixels;
    } else if (n is ScrollUpdateNotification && _status != null && (n.scrollDelta ?? 0) > 0) {
      _pull.value = math.max(0, _pull.value - n.scrollDelta!);
    }
    return false;
  }

  @override
  void dispose() {
    _doneTimer?.cancel();
    _wave.dispose();
    _settle.dispose();
    _pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final indicator = RefreshIndicator.noSpinner(
      key: _indicator,
      onRefresh: widget.onRefresh,
      onStatusChange: _onStatus,
      notificationPredicate: widget.notificationPredicate,
      child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
    );
    return LayoutBuilder(builder: (context, c) {
      if (c.maxHeight.isFinite && c.maxHeight > 0) _height = c.maxHeight;
      return _overlay(indicator);
    });
  }

  Widget _overlay(Widget indicator) {
    return Stack(children: [
      indicator,
      if (_done)
        Positioned(
          top: widget.edgeOffset + 14,
          left: 0,
          right: 0,
          child: const IgnorePointer(child: Center(child: HalftoneRefreshDone())),
        ),
      Positioned(
        top: widget.edgeOffset,
        left: 0,
        right: 0,
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: Listenable.merge([_settle, _pull]),
            builder: (context, _) {
              final shown = _settle.value;
              final phase = this.phase;
              if (shown <= 0 && phase == null) return const SizedBox.shrink();
              final progress = phase == HalftoneRefreshPhase.refreshing ? 1.0 : (_pull.value / _armDistance).clamp(0.0, 1.0);
              // Drops 8px with the pull and grows from 85% (never tucked under the bar), then waits while refreshing
              final travel = phase == HalftoneRefreshPhase.refreshing || phase == null ? 1.0 : progress;
              final eased = HMotion.standard.transform(travel);
              return Transform.translate(
                offset: Offset(0, 6 + 8 * eased),
                // Round 10: the plate is opaque from the first pixel of the pull (it used to fade in with it and let the
                // first post show through); only its dots and words fade in. It fades as a whole once it is leaving.
                child: Opacity(
                  opacity: (phase == null ? shown : 1.0).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: phase == null ? .85 + .15 * shown : .85 + .15 * eased,
                    child: Center(
                      child: HalftoneRefreshTag(
                        phase: phase ?? HalftoneRefreshPhase.refreshing,
                        progress: progress,
                        wave: _wave,
                        contentOpacity: phase == null ? 1 : math.min(1.0, .2 + progress * 1.6),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ]);
  }
}

/// The tag: a bordered plate holding [HalftoneRefreshDots] and a mono label.
class HalftoneRefreshTag extends StatelessWidget {
  final HalftoneRefreshPhase phase;
  final double progress;
  final Animation<double>? wave;

  /// How far the dots and the label have faded in; the plate itself is always opaque.
  final double contentOpacity;

  const HalftoneRefreshTag(
      {super.key, required this.phase, required this.progress, this.wave, this.contentOpacity = 1});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final s = HalftoneStrings.of(context);
    final label = switch (phase) {
      HalftoneRefreshPhase.pulling => s.pullToRefresh,
      HalftoneRefreshPhase.armed => s.releaseToRefresh,
      HalftoneRefreshPhase.refreshing => s.refreshing,
    };
    return Semantics(
      liveRegion: phase == HalftoneRefreshPhase.refreshing,
      label: label,
      child: ExcludeSemantics(
        child: Container(
          key: const ValueKey('halftone-refresh-tag'),
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: h.bg, border: Border.all(color: h.ink, width: 1.5)),
          child: Opacity(
            opacity: contentOpacity.clamp(0.0, 1.0),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              HalftoneRefreshDots(phase: phase, progress: progress, wave: wave),
              const SizedBox(width: 10),
              Text(label.toUpperCase(), maxLines: 1, style: HalftoneType.label(h.ink, size: 10.5)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 9 × 2 dots, 6px apart, with the red square: see the top of this file.
class HalftoneRefreshDots extends StatelessWidget {
  final HalftoneRefreshPhase phase;
  final double progress;
  final Animation<double>? wave;

  const HalftoneRefreshDots({super.key, required this.phase, required this.progress, this.wave});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final still = Halftone.reduceMotion(context);
    return RepaintBoundary(
      child: SizedBox(
        width: 54,
        height: 14,
        child: CustomPaint(
          painter: _DotsPainter(
            phase: phase,
            progress: progress,
            wave: still ? null : wave,
            ink: h.ink,
            accent: h.accent,
            bg: h.bg,
          ),
        ),
      ),
    );
  }
}

const _square = 'M-3.5 -3.5h7v7h-7z';

class _DotsPainter extends CustomPainter {
  final HalftoneRefreshPhase phase;
  final double progress;
  final Animation<double>? wave;
  final Color ink;
  final Color accent;
  final Color bg;

  _DotsPainter(
      {required this.phase, required this.progress, this.wave, required this.ink, required this.accent, required this.bg})
      : super(repaint: wave);

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 9;
    const step = 6.0;
    final dot = Paint()..color = ink;
    final red = Paint()..color = accent;
    final w = phase == HalftoneRefreshPhase.refreshing ? wave?.value : null;
    for (var c = 0; c < cols; c++) {
      for (var r = 0; r < 2; r++) {
        double radius;
        if (phase == HalftoneRefreshPhase.refreshing) {
          radius = w == null ? 1.7 : .7 + 1.6 * (.5 + .5 * math.sin(2 * math.pi * w - c * .7 - r * .9));
        } else {
          // Fills in from the left as the pull grows, each dot growing to full over its own ninth
          final grow = (progress * cols - c).clamp(0.0, 1.0);
          radius = 1.7 * grow;
        }
        if (radius <= .05) continue;
        inkDot(canvas, Offset(3 + c * step, 4 + r * step), radius, dot);
      }
    }
    // The red square: in the middle once armed, running along the dots while refreshing
    double? x;
    if (phase == HalftoneRefreshPhase.armed) {
      x = 3 + 4 * step;
    } else if (phase == HalftoneRefreshPhase.refreshing) {
      x = w == null ? 3 + 4 * step : 3 + 8 * step * HMotion.standard.transform(1 - (2 * w - 1).abs());
    }
    if (x != null) {
      canvas.save();
      canvas.translate(x, 7);
      inkRect(canvas, const Rect.fromLTWH(-4.5, -4.5, 9, 9), Paint()..color = bg);
      canvas.drawPath(svgPath(_square), red);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter old) =>
      old.phase != phase || old.progress != progress || old.ink != ink || old.accent != accent || old.bg != bg || old.wave != wave;
}
