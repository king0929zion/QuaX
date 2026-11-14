import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/halftone/widgets.dart';

/// The floating ink tag over a feed: "↑ 3 new posts" after a refresh brought posts above the ones being read, or
/// "↑ Back to top" when going back up from far down. Slides down from under the bar; a 48dp touch target.
class NewPostsPill extends StatelessWidget {
  final bool visible;
  final int count;
  final VoidCallback onTap;

  const NewPostsPill({super.key, required this.visible, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final s = HalftoneStrings.of(context);
    final reduce = Halftone.reduceMotion(context);
    final duration = reduce ? Duration.zero : HalftoneDurations.toast;
    final hasNew = count > 0;
    final text = hasNew ? s.newPosts(count) : s.backToTop;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, -.6),
        duration: duration,
        curve: kHalftoneEase,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: duration,
          curve: kHalftoneEase,
          child: Semantics(
            button: true,
            liveRegion: hasNew,
            label: text,
            child: ExcludeSemantics(
              child: HPressScale(
                scale: .96,
                onTap: onTap,
                child: Builder(
                  // 48dp tall to the finger, 36dp to the eye
                  builder: (context) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Container(
                      key: const ValueKey('new-posts-pill'),
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: h.ink,
                        border: hasNew ? Border(left: BorderSide(color: h.accent, width: 3)) : null,
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        HIcon(HIcons.arrowUp, size: 15, color: h.bg),
                        const SizedBox(width: 8),
                        Text(text.toUpperCase(), style: HalftoneType.label(h.bg, size: 11.5)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
