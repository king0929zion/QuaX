import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:quax/constants.dart';
import 'package:quax/home/_for_you.dart';
import 'package:quax/tweet/paginated_tweet_list.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/group/_feed_shell.dart';
import 'package:quax/group/feed_scroll_controller.dart';
import 'package:quax/group/group_model.dart';
import 'package:quax/group/group_screen.dart';
import 'package:quax/halftone/widgets.dart';

typedef FeedTabTitleBuilder = String Function(BuildContext context);

enum FeedTab { following, foryou }

class FeedTabOption {
  final FeedTab id;
  final FeedTabTitleBuilder titleBuilder;

  FeedTabOption(this.id, this.titleBuilder);
}

final List<FeedTabOption> feedTabs = [
  FeedTabOption(FeedTab.following, (c) => L10n.of(c).following),
  FeedTabOption(FeedTab.foryou, (c) => L10n.of(c).foryou),
];

FeedTab feedTabFromId(String? id) =>
    FeedTab.values.firstWhere((e) => e.name == id, orElse: () => FeedTab.following);

class FeedScreen extends StatefulWidget {
  final FeedScrollController scrollController;
  final String id;
  final String name;

  const FeedScreen({super.key, required this.scrollController, required this.id, required this.name});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> with SingleTickerProviderStateMixin {
  final TweetFeedController _feedController = TweetFeedController();
  FeedTab? _tab;
  TabController? _tabController;

  TabController _controllerFor(FeedTab tab) {
    return _tabController ??= TabController(
      length: feedTabs.length,
      initialIndex: feedTabs.indexWhere((e) => e.id == tab),
      animationDuration: HalftoneDurations.tabUnderline,
      vsync: this,
    )..addListener(() {
        final selected = feedTabs[_tabController!.index].id;
        if (selected != _tab) setState(() => _tab = selected);
      });
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BasePrefService prefs = PrefService.of(context);
    final tab = _tab ??= feedTabFromId(prefs.get<String>(optionHomeDefaultFeedTab));

    return GroupFeedShell(
      scrollController: widget.scrollController,
      groupId: widget.id,
      title: L10n.of(context).home,
      titleBuilder: (context) => Text(L10n.of(context).home),
      // `.ftabs`: following / for you, replacing the old dropdown
      tabs: HalftoneTabs(
        controller: _controllerFor(tab),
        tabs: feedTabs.map((e) => Tab(height: 44, text: e.titleBuilder(context))).toList(),
      ),
      actionsBuilder: (context) {
        final model = context.read<GroupModel>();
        return defaultGroupActions(
          context,
          model: model,
          showMore: tab == FeedTab.following,
        );
      },
      bodyBuilder: (context) {
        final Widget body = tab == FeedTab.following
            ? SubscriptionGroupScreenContent(id: widget.id)
            : ForYouTweets(_feedController, type: 'profile', includeReplies: false, pref: prefs);
        return HFadeIn(key: ValueKey(tab), child: body);
      },
    );
  }
}
