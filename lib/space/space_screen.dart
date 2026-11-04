import 'package:flutter_triple/flutter_triple.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/tokens.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/profile/profile.dart';
import 'package:quax/space/space.dart';
import 'package:quax/space/space_model.dart';
import 'package:quax/space/space_player.dart';
import 'package:quax/space/space_status.dart';
import 'package:quax/ui/errors.dart';
import 'package:quax/user.dart';
import 'package:quax/utils/urls.dart';
import 'package:share_plus/share_plus.dart';

class SpaceScreenArguments {
  final String id;
  final bool autoplay;

  SpaceScreenArguments(this.id, {this.autoplay = false});
}

void openSpace(BuildContext context, String id, {bool autoplay = false}) =>
    Navigator.pushNamed(context, routeSpace, arguments: SpaceScreenArguments(id, autoplay: autoplay));

class SpaceScreen extends StatelessWidget {
  const SpaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as SpaceScreenArguments;

    return Provider(
      create: (_) => SpaceModel(args.id)..load(),
      dispose: (_, SpaceModel model) => model.destroy(),
      child: Builder(
        builder: (context) {
          final model = context.read<SpaceModel>();
          return ScopedBuilder<SpaceModel, Space>.transition(
            store: model,
            onLoading: (_) => Scaffold(
              appBar: _SpaceAppBar(id: args.id),
              body: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            onError: (_, error) => Scaffold(
              appBar: _SpaceAppBar(id: args.id),
              body: FullPageErrorWidget(
                error: error,
                stackTrace: null,
                prefix: (l10n) => l10n.unable_to_load_the_space,
                onRetry: model.load,
              ),
            ),
            onState: (_, space) => Scaffold(
              appBar: _SpaceAppBar(id: args.id),
              body: _SpaceDetails(space: space, autoplay: args.autoplay),
            ),
          );
        },
      ),
    );
  }
}

class _SpaceAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String id;

  const _SpaceAppBar({required this.id});

  @override
  Size get preferredSize => const Size.fromHeight(kHalftoneBarHeight);

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final link = '${shareBaseUrlOf(PrefService.of(context))}/i/spaces/$id';
    return HalftoneAppBar(
      actions: [
        IconButton(
          icon: HalftoneIcon(Icons.open_in_browser, semanticLabel: l10n.open_in_browser),
          onPressed: () => openInDefaultBrowser('https://x.com/i/spaces/$id'),
        ),
        IconButton(
          icon: HalftoneIcon(Icons.share, semanticLabel: l10n.share),
          onPressed: () => SharePlus.instance.share(ShareParams(text: link)),
        ),
      ],
    );
  }
}

class _SpaceDetails extends StatelessWidget {
  final Space space;
  final bool autoplay;

  const _SpaceDetails({required this.space, required this.autoplay});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final h = Halftone.of(context);
    // Not a ListView: it would dispose of the player, and stop it, once scrolled off screen
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(18, 4, 18, 24 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StateChip(space: space),
          Text(space.title, style: HalftoneType.display(h.ink, size: 28).copyWith(height: 1.1)),
          const SizedBox(height: 10),
          Container(height: 2, color: h.ink),
          const SizedBox(height: 10),
          SpaceStatusLine(space: space, color: h.mute),
          if (space.canPlay) SpacePlayer(space: space, autoplay: autoplay),
          if (space.hosts.isNotEmpty) _ParticipantSection(title: l10n.space_hosts, users: space.hosts),
          if (space.speakers.isNotEmpty) _ParticipantSection(title: l10n.space_speakers, users: space.speakers),
        ],
      ),
    );
  }
}

/// Halftone state mark above the title: a mono label, red plate while live, ink frame when scheduled.
class _StateChip extends StatelessWidget {
  final Space space;

  const _StateChip({required this.space});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final h = Halftone.of(context);
    return switch (space.state) {
      SpaceState.live => _chip(Icons.graphic_eq, l10n.space_live, h.accent, h.accentInk, null),
      SpaceState.scheduled => _chip(Icons.schedule, l10n.space_not_started, Colors.transparent, h.ink, h.ink),
      // An ended space says so on its status line, under the title
      SpaceState.ended => const SizedBox.shrink(),
    };
  }

  Widget _chip(IconData icon, String label, Color background, Color foreground, Color? frame) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 12),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: background, border: frame == null ? null : Border.all(color: frame, width: 1.5)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        HalftoneIcon(icon, size: 13, color: foreground),
        const SizedBox(width: 6),
        Text(label.toUpperCase(), style: HalftoneType.mono(foreground, size: 11, weight: FontWeight.w600, tracking: 1)),
      ]),
    ),
  );
}

class _ParticipantSection extends StatelessWidget {
  final String title;
  final List<SpaceUser> users;

  const _ParticipantSection({required this.title, required this.users});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HalftoneSection(title, padding: const EdgeInsets.only(top: 22, bottom: 12)),
        Wrap(spacing: 6, runSpacing: 14, children: users.map((user) => _Participant(user: user)).toList()),
      ],
    );
  }
}

class _Participant extends StatelessWidget {
  final SpaceUser user;

  const _Participant({required this.user});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return InkWell(
      splashFactory: NoSplash.splashFactory,
      highlightColor: h.press,
      onTap: () => Navigator.pushNamed(
        context,
        routeProfile,
        arguments: ProfileScreenArguments.fromScreenName(user.screenName, null),
      ),
      child: SizedBox(
        width: 80,
        child: Column(
          children: [
            UserAvatar(uri: user.avatarUrl, size: 56),
            const SizedBox(height: 6),
            Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: HalftoneType.body(h.ink, size: 12.5, height: 1.3, weight: FontWeight.w600)),
            Text(
              '@${user.screenName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HalftoneType.mono(h.mute, size: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}
