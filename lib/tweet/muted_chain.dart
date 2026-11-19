import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:quax/client/client.dart';
import 'package:quax/tweet/mute_filter.dart';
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

/// Folds [chain] into a [MutedChainRow] when the local mute filter matches it, and unfolds it on "Show". Used where
/// the posts are not a [PaginatedTweetList]: the replies of a post and a profile's timeline. On a profile, pass its
/// [owner] so the owner's own posts stay visible (they are what was opened), while muted words and the other muted
/// accounts still fold. Follows the filter live, so muting from a post's menu folds the rest right away.
class MuteGate extends StatefulWidget {
  final TweetChain chain;
  final String? owner;
  final Widget child;

  const MuteGate({super.key, required this.chain, this.owner, required this.child});

  @override
  State<MuteGate> createState() => _MuteGateState();
}

class _MuteGateState extends State<MuteGate> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    if (_revealed) return widget.child;
    final filter = MuteFilter.fromPrefs(PrefService.of(context)).allowing(widget.owner);
    final match = filter.matchChain(widget.chain);
    if (match == null) return widget.child;
    return MutedChainRow(reason: match.reason, onShow: () => setState(() => _revealed = true));
  }
}
