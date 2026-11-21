import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/motion_art.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/tokens.dart';
import 'package:quax/space/space.dart';
import 'package:quax/ui/locale_fallback.dart';

String formatSpaceDuration(Duration duration) {
  final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  return duration.inHours > 0 ? '${duration.inHours}:$minutes:$seconds' : '${duration.inMinutes}:$seconds';
}

String _scheduledDate(DateTime? date) =>
    date == null ? '' : DateFormat.MMMEd(formattingLocale()).add_Hm().format(date.toLocal());

String _endedDetails(L10n l10n, Space space) => [
  l10n.space_ended,
  l10n.space_tuned_in(space.tunedInCount),
  if (space.duration != null) formatSpaceDuration(space.duration!),
].join(' · ');

class SpaceStatusLine extends StatelessWidget {
  final Space space;
  final Color? color;

  const SpaceStatusLine({super.key, required this.space, this.color});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final h = Halftone.of(context);
    final style = HalftoneType.mono(color ?? h.mute, size: 11.5);
    final (Widget? leading, String text) = switch (space.state) {
      SpaceState.live => (
        // Halftone: a square red block instead of a round dot
        // Round 10: and a short wave of dots, as if someone is talking (three loops, then still)
        Row(mainAxisSize: MainAxisSize.min, children: [
          DecoratedBox(
            decoration: BoxDecoration(color: h.accent),
            child: const SizedBox.square(dimension: 7),
          ),
          const SizedBox(width: 5),
          const HalftoneSpaceWave(height: 10),
        ]),
        '${l10n.space_live} · ${l10n.space_listening(space.listeningCount)}',
      ),
      SpaceState.ended => (null, _endedDetails(l10n, space)),
      SpaceState.scheduled => (HalftoneIcon(Icons.schedule, size: 14, color: color ?? h.mute), _scheduledDate(space.scheduledStart)),
    };
    return Row(
      children: [
        if (leading != null) ...[leading, const SizedBox(width: 6)],
        Flexible(
          child: Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
