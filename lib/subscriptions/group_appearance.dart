import 'package:material_ui/material_ui.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/tokens.dart';

typedef GroupTone = ({Color background, Color foreground});

/// The color of a group on the Halftone page: a flat plane tinted with the group color, and the color itself, darkened
/// on paper or lightened on ink so that it reads. A group without a color is a soft plane with ink.
GroupTone groupTone(BuildContext context, Color? color) {
  final h = Halftone.of(context);
  if (color == null) {
    return (background: h.soft, foreground: h.ink);
  }
  final dark = Theme.of(context).brightness == Brightness.dark;
  final hsl = HSLColor.fromColor(color);
  final ink = dark
      ? hsl.withLightness(hsl.lightness.clamp(0.66, 0.82)).toColor()
      : hsl.withLightness(hsl.lightness.clamp(0.22, 0.38)).toColor();
  return (background: Color.alphaBlend(color.withValues(alpha: dark ? 0.22 : 0.14), h.bg), foreground: ink);
}

const _maxShownGroupTags = 2;

class GroupTags extends StatelessWidget {
  final List<SubscriptionGroup> groups;

  const GroupTags({super.key, required this.groups});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        ...groups.take(_maxShownGroupTags).map((group) {
          final tone = groupTone(context, group.color);
          return _Tag(
            icon: group.iconData,
            label: group.name,
            background: tone.background,
            foreground: tone.foreground,
          );
        }),
        if (groups.length > _maxShownGroupTags)
          _Tag(
            label: '+${groups.length - _maxShownGroupTags}',
            background: Colors.transparent,
            foreground: h.mute,
            frame: h.line,
          ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color? frame;

  const _Tag({this.icon, required this.label, required this.background, required this.foreground, this.frame});

  @override
  Widget build(BuildContext context) {
    // `.tag`: a square, flat mono label
    final style = HalftoneType.mono(foreground, size: 10.5, weight: FontWeight.w600);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: background, border: frame == null ? null : Border.all(color: frame!)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[HalftoneIcon(icon, size: 12, color: foreground), const SizedBox(width: 4)],
          Flexible(
            child: Text(label, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
