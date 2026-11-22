import 'package:material_ui/material_ui.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/tweet/tweet.dart';

/// The footer "like" heart, Halftone style (`.act.like`):
///  * liking fills the heart in accent and plays `pop` (.5s, scale .6 → 1.38 → 1)
///    with a `burst` ring (scale .4 → 2.1, opacity .9 → 0) around it;
///  * the count rolls up (`roll`, .38s) to its new value;
///  * unliking just switches the glyph back.
class LikeButton extends StatelessWidget {
  final bool isLiked;
  final String label;
  final Color? color;
  final VoidCallback onPressed;

  /// Round 11: the tighter padding of the counted buttons in feeds.
  final bool compact;

  const LikeButton(
      {super.key,
      required this.isLiked,
      required this.label,
      required this.color,
      required this.onPressed,
      this.compact = false});

  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final c = color ?? (isLiked ? h.accent : h.mute);
    return TextButton.icon(
      onPressed: onPressed,
      style: compact ? footerCountedStyle : footerButtonStyle,
      icon: SizedBox.square(
        dimension: _iconSize,
        child: HPopBurst(
          active: isLiked,
          child: HalftoneIcon(isLiked ? Icons.favorite : Icons.favorite_border,
              size: _iconSize,
              color: c,
              semanticLabel: isLiked ? L10n.of(context).unlike : L10n.of(context).like),
        ),
      ),
      label: HRoll(label, style: HalftoneType.mono(c, size: 12, weight: FontWeight.w500)),
    );
  }
}
