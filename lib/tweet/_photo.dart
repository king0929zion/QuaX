import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/motion_art.dart';
import 'package:quax/halftone/texture.dart';
import 'package:quax/halftone/tokens.dart';
import 'package:quax/halftone/motion_art_r11.dart';

List<double> _doubleTapScales = <double>[1.0, 4.0];

class TweetPhoto extends StatefulWidget {
  final String uri;
  final BoxFit fit;
  final String? size;
  final bool pullToClose;
  final bool inPageView;

  const TweetPhoto(
      {super.key,
      required this.uri,
      this.fit = BoxFit.fitWidth,
      required this.size,
      required this.pullToClose,
      required this.inPageView});

  @override
  State<TweetPhoto> createState() => _TweetPhotoState();
}

class _TweetPhotoState extends State<TweetPhoto> with SingleTickerProviderStateMixin {
  Animation<double>? _doubleClickAnimation;
  late void Function() _doubleClickAnimationListener;
  late final AnimationController _doubleClickAnimationController =
      AnimationController(duration: HMotion.short, vsync: this);

  /// Round 11: where the last double tap landed in the viewer, and how many there were (each plays the pulse once).
  Offset? _pulseAt;
  bool _pulseIn = true;
  int _pulses = 0;

  void _pulse(Offset? global, bool zoomIn) {
    if (!widget.pullToClose || global == null || Halftone.reduceMotion(context)) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    setState(() {
      _pulseAt = box.globalToLocal(global);
      _pulseIn = zoomIn;
      _pulses++;
    });
  }

  @override
  void dispose() {
    _doubleClickAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final at = _pulseAt;
    final page = _buildPage(context);
    if (!widget.pullToClose) return page;
    // The page stays the first child either way, so a pulse never rebuilds the picture under the finger
    return Stack(fit: StackFit.passthrough, children: [
      page,
      if (at != null)
        Positioned(
        left: at.dx - HalftoneTapPulse.size / 2,
        top: at.dy - HalftoneTapPulse.size / 2,
        child: ExcludeSemantics(child: HalftoneTapPulse(key: ValueKey(_pulses), zoomIn: _pulseIn)),
      ),
    ]);
  }

  Widget _buildPage(BuildContext context) {
    return ExtendedImageSlidePage(
      slideAxis: SlideAxis.vertical,
      slidePageBackgroundHandler: (offset, pageSize) => defaultSlidePageBackgroundHandler(
        offset: offset,
        pageSize: pageSize,
        // The fullscreen viewer is always the dark media stage, in both themes
        color: widget.pullToClose ? const Color(0xFF0F0F0E) : Theme.of(context).scaffoldBackgroundColor,
        pageGestureAxis: SlideAxis.vertical,
      ),
      child: ExtendedImage.network(
        widget.size != null ? '${widget.uri}:${widget.size}' : widget.uri,
        cache: true,
        width: 5000,
        height: 5000,
        fit: widget.fit,
        mode: ExtendedImageMode.gesture,
        enableSlideOutPage: widget.pullToClose,
        // Round 10: while the picture loads, a halftone scan on the soft plane instead of a round spinner; the loaded
        // and failed states keep the package's own handling
        loadStateChanged: (state) => switch (state.extendedImageLoadState) {
              LoadState.loading => HalftonePhotoLoading(onDark: widget.pullToClose),
              // Round 12: a photo that just arrived comes up from the plate; one already in memory shows at once
              LoadState.completed => HalftoneImageFade(
                  synchronous: state.wasSynchronouslyLoaded, child: state.completedWidget),
              _ => null,
            },
        initGestureConfigHandler: (state) {
          return GestureConfig(
            inPageView: widget.inPageView,
            minScale: 0.9,
            animationMinScale: 0.7,
            maxScale: 4.0,
            animationMaxScale: 4.0,
            speed: 1.0,
            inertialSpeed: 100.0,
            initialScale: 1.0,
            initialAlignment: InitialAlignment.center,
          );
        },
        onDoubleTap: (ExtendedImageGestureState state) {
          final Offset? pointerDownPosition = state.pointerDownPosition;
          final double? begin = state.gestureDetails!.totalScale;
          double end;

          // Remove and stop any old animation
          _doubleClickAnimation?.removeListener(_doubleClickAnimationListener);
          _doubleClickAnimationController.stop();
          _doubleClickAnimationController.reset();

          if (begin == _doubleTapScales[0]) {
            end = _doubleTapScales[1];
          } else {
            end = _doubleTapScales[0];
          }

          _doubleClickAnimationListener = () {
            state.handleDoubleTap(scale: _doubleClickAnimation!.value, doubleTapPosition: pointerDownPosition);
          };

          _pulse(pointerDownPosition, end > (begin ?? 1));
          _doubleClickAnimation = _doubleClickAnimationController.drive(Tween<double>(begin: begin, end: end));
          _doubleClickAnimation!.addListener(_doubleClickAnimationListener);
          _doubleClickAnimationController.forward();
        },
      ),
    );
  }
}

/// A picture that is still loading: the soft plane (the dark stage in the viewer) with the dot scan in the middle.
class HalftonePhotoLoading extends StatelessWidget {
  final bool onDark;

  const HalftonePhotoLoading({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return ColoredBox(
      key: const ValueKey('halftone-photo-loading'),
      color: onDark ? const Color(0xFF0F0F0E) : h.soft,
      child: Center(child: HalftoneDotLoader(color: onDark ? const Color(0xFFF3F1EE) : h.mute)),
    );
  }
}
