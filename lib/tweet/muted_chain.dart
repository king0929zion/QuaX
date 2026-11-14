import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/halftone/widgets.dart';

/// A post hidden by the local mute filter, folded into one hairline row: the reason in mono, and "Show" to unfold it.
class MutedChainRow extends StatelessWidget {
  final String reason;
  final VoidCallback onShow;

  const MutedChainRow({super.key, required this.reason, required this.onShow});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final s = HalftoneStrings.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: h.line))),
      child: Semantics(
        button: true,
        label: '${s.mutedPost(reason)}. ${s.show}',
        child: ExcludeSemantics(
          child: InkWell(
            onTap: onShow,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: [
                  HIcon(HIcons.muted, size: 16, color: h.mute),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(s.mutedPost(reason),
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: HalftoneType.mono(h.mute, size: 12)),
                  ),
                  const SizedBox(width: 12),
                  Text(s.show.toUpperCase(), style: HalftoneType.label(h.ink, size: 11)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
