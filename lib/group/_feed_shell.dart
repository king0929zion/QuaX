import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/group/_settings.dart';
import 'package:quax/group/feed_refresh_controller.dart';
import 'package:quax/group/group_model.dart';
import 'package:quax/subscriptions/users_model.dart';

class GroupFeedShell extends StatefulWidget {
  final ScrollController scrollController;
  final String groupId;
  final WidgetBuilder titleBuilder;
  final WidgetBuilder bodyBuilder;
  final List<Widget> Function(BuildContext) actionsBuilder;

  /// Halftone large title. When null, the group's own name is shown.
  final String? title;

  /// `.meta` line under the large title.
  final Widget? meta;

  /// Sticky `.ftabs` under the title.
  final PreferredSizeWidget? tabs;

  /// Leading bar button (the drawer button on Home, back on pushed routes).
  final Widget? leading;

  const GroupFeedShell({
    super.key,
    required this.scrollController,
    required this.groupId,
    required this.titleBuilder,
    required this.bodyBuilder,
    required this.actionsBuilder,
    this.title,
    this.meta,
    this.tabs,
    this.leading,
  });

  @override
  State<GroupFeedShell> createState() => _GroupFeedShellState();
}

class _GroupFeedShellState extends State<GroupFeedShell> with AutomaticKeepAliveClientMixin<GroupFeedShell> {
  late final GroupModel _groupModel;
  final FeedRefreshController _feedRefreshController = FeedRefreshController();
  int _refreshCounter = 0;
  // Cached refs captured in didChangeDependencies — accessing the InheritedWidget
  // tree via context.read in dispose() triggers a framework warning, since
  // ancestors may already be unmounted by then.
  SubscriptionsModel? _subscriptionsModel;
  GroupsModel? _groupsModel;

  late final String _callbackKey = 'GroupFeedShell-${widget.groupId}-${identityHashCode(this)}';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _groupModel = GroupModel(widget.groupId)..loadGroup();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newSubs = context.read<SubscriptionsModel>();
    final newGroups = context.read<GroupsModel>();
    if (!identical(newSubs, _subscriptionsModel) || !identical(newGroups, _groupsModel)) {
      _subscriptionsModel?.removeReloadListener(_callbackKey);
      _groupsModel?.removeReloadListener(_callbackKey);
      _subscriptionsModel = newSubs;
      _groupsModel = newGroups;
      _subscriptionsModel!.addReloadListener(_callbackKey, _onReload);
      _groupsModel!.addReloadListener(_callbackKey, _onReload);
    }
  }

  // Triggered when subscriptions or group memberships change. Refresh the group
  // state and bump the counter to remount the body — for pushed-route feeds
  // this drops the stale (cached, just-invalidated) PagingController so the
  // inner state re-fetches a fresh one from the cache.
  void _onReload() {
    if (!mounted) return;
    setState(() {
      _groupModel.loadGroup();
      _refreshCounter++;
    });
  }

  @override
  void dispose() {
    _subscriptionsModel?.removeReloadListener(_callbackKey);
    _groupsModel?.removeReloadListener(_callbackKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Provider<GroupModel>.value(
      value: _groupModel,
      builder: (context, child) {
        return Provider<FeedRefreshController>.value(
          value: _feedRefreshController,
          child: ExtendedNestedScrollView(
            controller: widget.scrollController,
            onlyOneScrollInBody: true,
            pinnedHeaderSliverHeightBuilder: () =>
                HalftoneLargeTitleSliver.pinnedHeight(context, withTabs: widget.tabs != null),
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              Widget header(String title, int? count) => HalftoneLargeTitleSliver(
                    title: title,
                    leading: widget.leading ?? _defaultLeading(context),
                    meta: widget.meta ?? _defaultMeta(context, count),
                    actions: widget.actionsBuilder(context),
                    bottom: widget.tabs,
                  );
              return [
                ScopedBuilder<GroupModel, SubscriptionGroupGet>(
                  store: _groupModel,
                  onLoading: (_) => header(widget.title ?? '', null),
                  onError: (_, _) => header(widget.title ?? '', null),
                  onState: (_, group) => header(
                      widget.title ?? (group.name.isEmpty ? L10n.of(context).feed : group.name),
                      group.id.isEmpty ? null : group.feedSubscriptions.length),
                ),
              ];
            },
            body: KeyedSubtree(
              key: ValueKey(_refreshCounter),
              child: widget.bodyBuilder(context),
            ),
          ),
        );
      },
    );
  }
}

Widget? _defaultLeading(BuildContext context) {
  final route = ModalRoute.of(context);
  if (route != null && route.canPop) {
    return IconButton(
      icon: const HIcon(HIcons.back, size: 22),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => Navigator.maybePop(context),
    );
  }
  final scaffold = Scaffold.maybeOf(context);
  if (scaffold != null && scaffold.hasDrawer) {
    return HalftoneDrawerButton(onPressed: scaffold.openDrawer);
  }
  return null;
}

Widget _defaultMeta(BuildContext context, int? count) {
  final date = DateFormat.MMMEd(Localizations.localeOf(context).toLanguageTag()).format(DateTime.now());
  return HalftoneMeta(
    accent: count?.toString(),
    text: count == null ? date : '${L10n.of(context).subscriptions} · $date',
  );
}

/// The square account plane of the prototype's bar, here opening the drawer.
class HalftoneDrawerButton extends StatelessWidget {
  final VoidCallback onPressed;

  const HalftoneDrawerButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: HPressScale(
          onTap: onPressed,
          semanticLabel: MaterialLocalizations.of(context).openAppDrawerTooltip,
          child: const HalftoneInitialAvatar(text: 'Q', size: 30, accent: true),
        ),
      ),
    );
  }
}

/// Builds the standard action-bar icons shared by group feeds:
/// optional "more" (group settings), optional "scroll-to-top", refresh, and
/// the global settings button.
List<Widget> defaultGroupActions(
  BuildContext context, {
  required GroupModel model,
  ScrollController? scrollToTopController,
  bool showMore = true,
  bool showRefresh = true,
  VoidCallback? onRefresh,
  List<Widget> extra = const [],
}) {
  return [
    if (showMore)
      IconButton(
          icon: HalftoneIcon(Icons.more_vert, size: 22, semanticLabel: L10n.of(context).more_options),
          onPressed: () => showFeedSettings(context, model)),
    if (scrollToTopController != null)
      IconButton(
          icon: HIcon(HIcons.arrowUp, size: 22, semanticLabel: L10n.of(context).scroll_to_top),
          onPressed: () async {
            final disableAnimations = PrefService.of(context).get(optionDisableAnimations) == true;
            await scrollToTopController.animateTo(0,
                duration: disableAnimations ? Duration.zero : const Duration(seconds: 1),
                curve: Curves.easeInOut);
          }),
    if (showRefresh)
      IconButton(
          icon: HIcon(HIcons.refresh, size: 22, semanticLabel: L10n.of(context).refresh),
          onPressed: onRefresh ?? () async => await context.read<FeedRefreshController>().refresh()),
    IconButton(
        icon: HIcon(HIcons.settings, size: 22, semanticLabel: L10n.of(context).settings),
        onPressed: () => Navigator.pushNamed(context, routeSettings)),
    ...extra,
  ];
}
