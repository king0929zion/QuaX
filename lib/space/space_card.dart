import 'package:flutter_triple/flutter_triple.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quax/halftone/motion_art.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/tokens.dart';
import 'package:quax/space/space.dart';
import 'package:quax/space/space_model.dart';
import 'package:quax/space/space_screen.dart';
import 'package:quax/space/space_status.dart';
import 'package:quax/ui/errors.dart';
import 'package:quax/user.dart';

/// The card of a tweet that links to a space: X only sends its id, so the space is loaded here.
class SpaceCard extends StatelessWidget {
  final String id;

  const SpaceCard({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return Provider(
      // A card reused for another post should load that post's space
      key: ValueKey(id),
      create: (_) => SpaceModel(id)..load(),
      dispose: (_, SpaceModel model) => model.destroy(),
      child: Builder(
        builder: (context) {
          final model = context.read<SpaceModel>();
          return ScopedBuilder<SpaceModel, Space>(
            store: model,
            onLoading: (_) => const _SpaceCardFrame(
              child: SizedBox(height: 180, child: Center(child: HalftoneDotLoader())),
            ),
            onError: (context, error) => ErrorCard(
              error: error,
              stackTrace: null,
              prefix: (l10n) => l10n.unable_to_load_the_space,
              onRetry: model.load,
            ),
            onState: (_, space) => _SpaceCardFrame(
              space: space,
              child: _SpaceCardContent(space: space),
            ),
          );
        },
      ),
    );
  }
}

/// Halftone frame of a space: a hairline box with an ink rule on top, red when the space is live.
class _SpaceCardFrame extends StatelessWidget {
  final Space? space;
  final Widget child;

  const _SpaceCardFrame({this.space, required this.child});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final space = this.space;
    final live = space?.state == SpaceState.live;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      width: double.infinity,
      decoration: BoxDecoration(
        color: h.bg,
        border: Border(
          top: BorderSide(color: live ? h.accent : h.ink, width: 2),
          left: BorderSide(color: h.line),
          right: BorderSide(color: h.line),
          bottom: BorderSide(color: h.line),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: space == null ? null : () => openSpace(context, space.id),
          splashFactory: NoSplash.splashFactory,
          highlightColor: h.press,
          child: child,
        ),
      ),
    );
  }
}

class _SpaceCardContent extends StatelessWidget {
  final Space space;

  const _SpaceCardContent({required this.space});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final host = space.hosts.firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            HalftoneIcon(Icons.mic, size: 13, color: space.state == SpaceState.live ? h.accent : h.mute),
            const SizedBox(width: 6),
            Text('SPACE', style: HalftoneType.mono(space.state == SpaceState.live ? h.accent : h.mute, size: 10.5, tracking: .12)),
          ]),
          const SizedBox(height: 10),
          if (host != null) ...[_HostRow(host: host), const SizedBox(height: 10)],
          Text(
            space.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: HalftoneType.title(h.ink, size: 17, tracking: -.01).copyWith(height: 1.25),
          ),
          const SizedBox(height: 6),
          SpaceStatusLine(space: space, color: h.mute),
          const SizedBox(height: 12),
          SpaceListenButton(space: space),
        ],
      ),
    );
  }
}

class _HostRow extends StatelessWidget {
  final SpaceUser host;

  const _HostRow({required this.host});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Row(
      children: [
        UserAvatar(uri: host.avatarUrl, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            host.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HalftoneType.body(h.ink, size: 13.5, height: 1.2, weight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        DecoratedBox(
          decoration: BoxDecoration(border: Border.all(color: h.ink)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            child: Text(L10n.of(context).space_host.toUpperCase(), style: HalftoneType.mono(h.ink, size: 9.5, tracking: .06)),
          ),
        ),
      ],
    );
  }
}

/// Says whether the space can be listened to, and opens it when it can.
class SpaceListenButton extends StatelessWidget {
  final Space space;

  const SpaceListenButton({super.key, required this.space});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final h = Halftone.of(context);
    final live = space.state == SpaceState.live;
    final (IconData icon, String label) = switch (space.state) {
      SpaceState.live => (Icons.graphic_eq, l10n.space_listen_live),
      SpaceState.ended when space.canPlay => (Icons.play_arrow, l10n.space_play_recording),
      SpaceState.ended => (Icons.mic_off, l10n.space_no_recording),
      SpaceState.scheduled => (Icons.event, l10n.space_not_started),
    };
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        // Ink plate (red while live), square like every Halftone button
        style: FilledButton.styleFrom(
          backgroundColor: live ? h.accent : h.ink,
          foregroundColor: live ? h.accentInk : h.bg,
          disabledBackgroundColor: h.soft,
          disabledForegroundColor: h.mute,
          shape: const RoundedRectangleBorder(),
          minimumSize: const Size.fromHeight(44),
        ),
        onPressed: space.canPlay ? () => openSpace(context, space.id, autoplay: true) : null,
        icon: HalftoneIcon(icon, size: 16),
        label: Text(label.toUpperCase(), style: HalftoneType.mono(live ? h.accentInk : (space.canPlay ? h.bg : h.mute), size: 12, weight: FontWeight.w600, tracking: .08)),
      ),
    );
  }
}
