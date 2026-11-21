import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/motion_art.dart';
import 'package:quax/halftone/tokens.dart';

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
      AnimationController(duration: const Duration(milliseconds: 150), vsync: this);

  @override
  Widget build(BuildContext context) {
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
        loadStateChanged: (state) => state.extendedImageLoadState == LoadState.loading
            ? HalftonePhotoLoading(onDark: widget.pullToClose)
            : null,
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
