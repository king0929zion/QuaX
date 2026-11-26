// Halftone loading states, used in place of Material's round spinner everywhere a page or a list loads:
// a 2px hairline track with a red block running across it, and a skeleton of posts for the feeds.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/halftone/widgets.dart';

/// `.ld`: a 48×2 hairline track with a 14px red block sweeping across it on the Halftone ease. Still (block at the
/// start) when animations are off. Announced as "Loading" to screen readers.
class HalftoneLoading extends StatefulWidget {
  /// Shows the mono "LOADING" label under the track.
  final bool label;
  final double width;

  const HalftoneLoading({super.key, this.label = false, this.width = 48});

  /// Centered in the space it is given, as a whole page loads.
  static Widget page({Key? key, bool label = true}) => Center(key: key, child: HalftoneLoading(label: label));

  @override
  State<HalftoneLoading> createState() => _HalftoneLoadingState();
}

class _HalftoneLoadingState extends State<HalftoneLoading> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: HMotion.extraLong);

  // Round 12: a load that ends within [HMotion.short] never flashes a loader; a longer one fades it in
  late final AnimationController _appear = AnimationController(vsync: this, duration: HMotion.short);
  Timer? _appearTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Halftone.reduceMotion(context)) {
      _c.stop();
      _appearTimer?.cancel();
      _appear.value = 1;
    } else {
      if (!_c.isAnimating) _c.repeat(reverse: true);
      if (_appear.value == 0 && _appearTimer == null) {
        _appearTimer = Timer(HMotion.short, () {
          if (mounted) _appear.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _appearTimer?.cancel();
    _appear.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    const block = 14.0;
    final track = SizedBox(
      width: widget.width,
      height: 2,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          // Sine in-out: the block slows the same way at both ends, so the ping-pong never jerks on the way back
          final t = .5 - .5 * math.cos(math.pi * _c.value);
          return Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned.fill(child: ColoredBox(color: h.line)),
            Positioned(left: (widget.width - block) * t, top: 0, bottom: 0, width: block, child: ColoredBox(color: h.accent)),
          ]);
        },
      ),
    );
    final text = HalftoneStrings.of(context).loading;
    return Semantics(
      label: text,
      liveRegion: true,
      child: ExcludeSemantics(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _appear, curve: HMotion.standard),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            track,
            if (widget.label) ...[
              const SizedBox(height: 10),
              Text(text.toUpperCase(), style: HalftoneType.label(h.mute)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// A feed while its first page loads: [count] posts drawn as a square avatar plane and shimmering bars, split by
/// hairlines, so the layout does not jump when the posts arrive.
class HalftoneTweetSkeleton extends StatelessWidget {
  final int count;

  const HalftoneTweetSkeleton({super.key, this.count = 5});

  static const _widths = [
    [1.0, .9, .62],
    [.94, .7],
    [1.0, .96, .84, .4],
    [.88, .58],
    [1.0, .76, .5],
  ];

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Semantics(
      label: HalftoneStrings.of(context).loading,
      child: ExcludeSemantics(
        // Never overflows: in a short space, the posts that do not fit are cut off
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < count; i++)
              DecoratedBox(
                key: ValueKey('skeleton-$i'),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: h.line))),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 40, height: 40, child: ColoredBox(color: h.soft)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        FractionallySizedBox(
                          widthFactor: .42,
                          child: SizedBox(height: 10, child: ColoredBox(color: h.line)),
                        ),
                        const SizedBox(height: 4),
                        HShimmer(widths: _widths[i % _widths.length], barHeight: 9),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
