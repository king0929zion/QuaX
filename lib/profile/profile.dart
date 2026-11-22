import 'package:quax/halftone/states.dart';
import 'package:extended_image/extended_image.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:quax/constants.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/profile/_follows.dart';
import 'package:quax/profile/_media_grid.dart';
import 'package:quax/profile/_saved.dart';
import 'package:quax/profile/_tweets.dart';
import 'package:quax/profile/media_kind.dart';
import 'package:quax/ui/reselectable_tab_bar.dart';
import 'package:quax/profile/profile_model.dart';
import 'package:quax/search/search.dart';
import 'package:quax/tweet/_media.dart';
import 'package:quax/ui/errors.dart';
import 'package:quax/user.dart';
import 'package:quax/utils/urls.dart';
import 'package:quax/ui/link_style.dart';
import 'package:quax/utils/rich_text.dart';
import 'package:intl/intl.dart';
import 'package:quax/ui/locale_fallback.dart';
import 'package:measure_size/measure_size.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:quax/subscriptions/users_model.dart';
import 'package:share_plus/share_plus.dart';
import 'package:quax/halftone/motion_art_r11.dart';

typedef TabTitleBuilder = String Function(BuildContext context);

class NavigationTab {
  final ProfileTabs id;
  final TabTitleBuilder titleBuilder;

  NavigationTab(this.id, this.titleBuilder);
}

final List<NavigationTab> profileTabs = [
  NavigationTab(ProfileTabs.posts, (c) => L10n.of(c).tweets),
  NavigationTab(ProfileTabs.postsAndReplies, (c) => L10n.of(c).tweets_and_replies),
  NavigationTab(ProfileTabs.media, (c) => L10n.of(c).media),
  NavigationTab(ProfileTabs.saved, (c) => L10n.of(c).saved),
];

class ProfileScreenArguments {
  final String? id;
  final String? screenName;
  final int? tabIndex;

  ProfileScreenArguments(this.id, this.screenName, this.tabIndex);

  factory ProfileScreenArguments.fromId(String id, int? tabIndex) {
    return ProfileScreenArguments(id, null, tabIndex);
  }

  factory ProfileScreenArguments.fromScreenName(String screenName, int? tabIndex) {
    return ProfileScreenArguments(null, screenName, tabIndex);
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as ProfileScreenArguments;

    return Provider(
        create: (context) {
          final subscriptions = context.read<SubscriptionsModel>();
          return ProfileModel()
            ..observer(onState: (profile) => subscriptions.refreshSubscriptions([profile.user]))
            ..loadProfileByScreenName(args.screenName!);
        },
        child: _ProfileScreen(id: args.id, screenName: args.screenName, tabIndex: args.tabIndex));
  }
}

class _ProfileScreen extends StatelessWidget {
  final String? id;
  final String? screenName;
  final int? tabIndex;

  const _ProfileScreen({required this.id, required this.screenName, required this.tabIndex});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScopedBuilder<ProfileModel, Profile>.transition(
        store: context.read<ProfileModel>(),
        onError: (_, error) => FullPageErrorWidget(
          error: error,
          stackTrace: null,
          prefix: (l10n) => l10n.unable_to_load_the_profile,
          screenName: screenName,
          onRetry: () {
            if (id != null) {
              return context.read<ProfileModel>().loadProfileById(id!);
            } else {
              return context.read<ProfileModel>().loadProfileByScreenName(screenName!);
            }
          },
        ),
        onLoading: (_) => HalftoneLoading.page(),
        onState: (_, state) => ProfileScreenBody(profile: state, defaultTabIndex: tabIndex),
      ),
    );
  }
}

class ProfileScreenBody extends StatefulWidget {
  final Profile profile;
  final int? defaultTabIndex;

  const ProfileScreenBody({super.key, required this.profile, required this.defaultTabIndex});

  @override
  State<StatefulWidget> createState() => _ProfileScreenBodyState();
}

class _ProfileScreenBodyState extends State<ProfileScreenBody> with TickerProviderStateMixin {
  static const defaultHeight = 256.12345;

  final GlobalKey<NestedScrollViewState> nestedScrollViewKey = GlobalKey();

  late TabController _tabController;

  final _mediaKind = MediaKindModel();
  final GlobalKey _mediaTabKey = GlobalKey();

  bool _showBackToTopButton = false;

  double headerHeight = defaultHeight;
  bool headerResized = false;

  NumberFormat numberFormat = NumberFormat.compact(locale: formattingLocale());

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      var nestedScrollViewState = nestedScrollViewKey.currentState;
      if (nestedScrollViewState == null) {
        return;
      }

      nestedScrollViewState.innerController.addListener(_listen);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    ProfileTabs defaultProfileTab = ProfileTabs.values.byName(PrefService.of(context).get(optionDefaultProfileTab));
    final int initialTabIdx = widget.defaultTabIndex ?? profileTabs.indexWhere((e) => e.id == defaultProfileTab);

    _tabController = TabController(length: 4, vsync: this, initialIndex: initialTabIdx);
  }

  @override
  void dispose() {
    nestedScrollViewKey.currentState?.innerController.removeListener(_listen);
    _mediaKind.destroy();

    super.dispose();
  }

  Widget _tab(NavigationTab tab) {
    final title = Text(tab.titleBuilder(context), textAlign: TextAlign.center);
    if (tab.id != ProfileTabs.media) return Tab(child: title);

    return Tab(key: _mediaTabKey, child: Row(mainAxisSize: MainAxisSize.min, children: [title, const HalftoneIcon(Icons.keyboard_arrow_down, size: 18)]));
  }

  void _onTabReselect(int index) {
    if (profileTabs[index].id == ProfileTabs.media) _pickMediaKind();
  }

  Future<void> _pickMediaKind() async {
    final box = _mediaTabKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;

    final tab = box.localToGlobal(Offset.zero) & box.size;
    final kind = await showMenu<MediaKind>(
      context: context,
      position: RelativeRect.fromRect(tab, Offset.zero & overlay.size),
      items: [
        for (final (kind, label) in [
          (MediaKind.videos, L10n.of(context).videos),
          (MediaKind.photos, L10n.of(context).photos),
        ])
          CheckedPopupMenuItem(value: kind, checked: kind == _mediaKind.state, child: Text(label)),
      ],
    );
    if (kind != null) _mediaKind.select(kind);
  }

  void _listen() {
    var nestedScrollViewState = nestedScrollViewKey.currentState;
    if (nestedScrollViewState == null) {
      return;
    }

    if (!nestedScrollViewState.innerController.hasClients) {
      return;
    }

    // Show the "scroll to top" button if we scroll down a bit, and hide it if we go back above
    if (nestedScrollViewState.innerController.positions.any((element) => element.pixels >= 400)) {
      if (!_showBackToTopButton) {
        setState(() {
          _showBackToTopButton = true;
        });
      }
    } else {
      if (_showBackToTopButton) {
        setState(() {
          _showBackToTopButton = false;
        });
      }
    }
  }

  void _onHeaderResized(Size size) {
    setState(() {
      headerHeight = size.height;
      headerResized = true;
    });
  }

  void _scrollToTop() {
    // We scroll the outer controller (the whole nested scroll view and children) to the top
    // TODO: No animation due to Flutter crashing on huge lists (https://github.com/flutter/flutter/issues/52207) (#607)
    nestedScrollViewKey.currentState?.outerController.jumpTo(0);
  }

  /// X sends no post of a protected account to someone who does not follow it.
  Widget _postsOrProtected(Widget posts) => widget.profile.postsHidden
      ? SingleChildScrollView(
          child: StatusCard(
              icon: Icons.lock_outline,
              title: L10n.current.protected_posts_title,
              details: L10n.current.protected_posts_message(widget.profile.user.screenName ?? ''),
              actions: const [],
              level: StatusLevel.info))
      : posts;

  @override
  Widget build(BuildContext context) {
    // TODO: This shouldn't happen before the profile is loaded
    var user = widget.profile.user;
    if (user.idStr == null) {
      return Container();
    }

    // Make the app bar height the correct aspect ratio based on the header image size (1500x500)
    var mediaQuery = MediaQuery.of(context);
    var deviceSize = mediaQuery.size;
    var bannerHeight = deviceSize.width * (500 / 1500);

    // The flexible space starts behind the status bar, so these offsets must not depend on its height
    var profileImageTop = bannerHeight - 44;
    var profileActionsTop = bannerHeight + 8;
    var profileStuffTop = bannerHeight + 48;

    var theme = Theme.of(context);
    final h = Halftone.of(context);

    var banner = user.profileBannerUrl;
    var bannerImage = banner == null
        ? HalftoneBanner(height: bannerHeight)
        : Semantics(
            button: true,
            label: L10n.of(context).profile_banner,
            child: GestureDetector(
              child: ExtendedImage.network(banner, fit: BoxFit.cover, width: deviceSize.width, height: bannerHeight),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        TweetMediaView(
                            initialIndex: 0,
                            media: [createMediaFromUrl(user.profileBannerUrl, bannerHeight)],
                            username: user.screenName ?? "Unknown",
                            tweetMedia: false),
                  ),
                );
              },
            ),
          );

    // The expanded app bar must hold the header and the tab bar; SliverAppBar adds the status bar height itself
    var appBarHeight = profileStuffTop + 16 + headerHeight + kToolbarHeight - mediaQuery.padding.top;

    var metadataTextStyle = HalftoneType.body(Halftone.of(context).mute, size: 12.5, height: 1.3);
    var prefs = PrefService.of(context, listen: false);

    var shareBaseUrl = shareBaseUrlOf(prefs);

    List<RichTextPart> descParts = [];
    if (user.description != null && user.description!.isNotEmpty) {
      descParts = buildRichText(context, user.description!, user.entities!.description!);
    }

    return Scaffold(
      body: Stack(children: [
        ExtendedNestedScrollView(
          key: nestedScrollViewKey,
          onlyOneScrollInBody: true,
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                  expandedHeight: appBarHeight,
                  floating: true,
                  pinned: true,
                  snap: false,
                  forceElevated: innerBoxIsScrolled,
                  automaticallyImplyLeading: false,
                  // One hairline under the tabs: the outer bar's; the inner bar and the tab bar draw none
                  bottom: AppBar(
                      automaticallyImplyLeading: false,
                      toolbarHeight: kTextTabBarHeight + 2,
                      shape: const Border(),
                      backgroundColor: theme.colorScheme.surface,
                      flexibleSpace: ReselectableTabBar(
                        controller: _tabController,
                        onReselect: _onTabReselect,
                        tabs: profileTabs.map(_tab).toList(),
                        dividerColor: Colors.transparent,
                      )),
                  flexibleSpace: FlexibleSpaceBar(
                    centerTitle: true,
                    background: SafeArea(
                      top: false,
                      child: Stack(children: <Widget>[
                        Container(alignment: Alignment.topCenter, child: bannerImage),
                        // Flat planes: the banner meets the page on a hard edge with an ink rule
                        Positioned(
                          left: 0,
                          right: 0,
                          top: bannerHeight - 2,
                          height: 2,
                          child: ColoredBox(color: h.ink),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          top: bannerHeight,
                          bottom: 0,
                          child: ColoredBox(color: h.bg),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Flexible(
                                child: Container(
                                  margin: EdgeInsets.fromLTRB(16, profileStuffTop, 16, 0),
                                  child: MeasureSize(onChange: _onHeaderResized, child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(user.name!,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                // `.pi h2`: display 800 28px, tight tracking
                                                style: HalftoneType.title(h.ink,
                                                    size: 26, weight: FontWeight.w800, tracking: -.03)),
                                          ),
                                          if (user.verified ?? false) const SizedBox(width: 6),
                                          if (user.verified ?? false)
                                            HalftoneIcon(Icons.verified, size: 20, color: h.accent),
                                          if (user.protected ?? false) const SizedBox(width: 6),
                                          if (user.protected ?? false)
                                            HalftoneIcon(Icons.lock, size: 20, color: h.ink)
                                        ],
                                      ),
                                      Container(
                                        margin: const EdgeInsets.only(bottom: 8),
                                        child: Text('@${(user.screenName!)}',
                                            style: HalftoneType.mono(h.mute, size: 13)),
                                      ),
                                      if (user.description != null && user.description!.isNotEmpty)
                                        Container(
                                              margin: const EdgeInsets.only(bottom: 8),
                                              child: SelectableText.rich(
                                                  minLines: 1,
                                                  maxLines: 5,
                                                  TextSpan(
                                                      style: HalftoneType.body(h.ink, size: 14.5, height: 1.5),
                                                      children: displayRichText(descParts, linkStyle(context))
                                                  ))),
                                      Padding(
                                            padding: const EdgeInsets.only(bottom: 8.0),
                                            child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                mainAxisAlignment: MainAxisAlignment.end,
                                                children: [
                                                  Scrollbar(
                                                      child: SingleChildScrollView(
                                                          scrollDirection: Axis.horizontal,
                                                          child: Row(children: [
                                                            if (user.location != null && user.location!.isNotEmpty)
                                                              Padding(
                                                                padding: const EdgeInsets.symmetric(
                                                                    vertical: 2, horizontal: 0),
                                                                child: Row(
                                                                  crossAxisAlignment: CrossAxisAlignment.center,
                                                                  children: [
                                                                    HalftoneIcon(Icons.location_on,
                                                                        size: 12,
                                                                        color: h.mute),
                                                                    const SizedBox(width: 4),
                                                                    Text(user.location!, style: metadataTextStyle),
                                                                    const SizedBox(
                                                                      width: 8,
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            if (user.url != null && user.url!.isNotEmpty)
                                                              Padding(
                                                                  padding: const EdgeInsets.symmetric(
                                                                      vertical: 2, horizontal: 0),
                                                                  child: Row(
                                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                                    children: [
                                                                      HalftoneIcon(Icons.link,
                                                                          size: 12,
                                                                          color: h.mute),
                                                                      const SizedBox(width: 4),
                                                                      Builder(builder: (context) {
                                                                        var url = user.entities?.url?.urls?.firstWhere(
                                                                            (element) => element.url == user.url);

                                                                        if (url == null) {
                                                                          return Container();
                                                                        }

                                                                        var displayUrl = url.displayUrl ?? url.url;
                                                                        var expandedUrl = url.expandedUrl ?? url.url;

                                                                        var textStyle = metadataTextStyle;
                                                                        if (displayUrl == null || expandedUrl == null) {
                                                                          return Text(L10n.current.unsupported_url,
                                                                              style: textStyle.copyWith(
                                                                                  color: theme.hintColor));
                                                                        }

                                                                        return InkWell(
                                                                          child: Text(displayUrl,
                                                                              style: textStyle.copyWith(color: h.accent)),
                                                                          onTap: () => openUri(context, expandedUrl),
                                                                        );
                                                                      }),
                                                                      const SizedBox(
                                                                        width: 8,
                                                                      ),
                                                                    ],
                                                                  )),
                                                            if (user.createdAt != null)
                                                              Padding(
                                                                padding: const EdgeInsets.symmetric(
                                                                    vertical: 2, horizontal: 0),
                                                                child: Row(
                                                                  crossAxisAlignment: CrossAxisAlignment.center,
                                                                  children: [
                                                                    HalftoneIcon(Icons.calendar_today,
                                                                        size: 12,
                                                                        color: h.mute),
                                                                    const SizedBox(width: 4),
                                                                    Text(
                                                                        L10n.of(context).joined(DateFormat('MMMM yyyy', formattingLocale())
                                                                            .format(user.createdAt!)),
                                                                        style: metadataTextStyle),
                                                                  ],
                                                                ),
                                                              ),
                                                          ]))),
                                                  Scrollbar(
                                                      child: SingleChildScrollView(
                                                          scrollDirection: Axis.horizontal,
                                                          child: Row(
                                                            children: [
                                                              if (user.friendsCount != null)
                                                                InkWell(
                                                                    onTap: () => Navigator.of(context).push(
                                                                        MaterialPageRoute(
                                                                            builder: ((context) => ProfileFollows(
                                                                                user: user, type: 'following')))),
                                                                    child: Padding(
                                                                      padding: const EdgeInsets.symmetric(
                                                                          vertical: 2, horizontal: 0),
                                                                      child: Row(
                                                                        crossAxisAlignment: CrossAxisAlignment.center,
                                                                        children: [
                                                                          HalftoneIcon(Icons.person,
                                                                              size: 12,
                                                                              color: h.mute),
                                                                          const SizedBox(width: 4),
                                                                          Text.rich(TextSpan(children: [
                                                                            TextSpan(
                                                                                text: numberFormat.format(
                                                                                    widget.profile.user.friendsCount),
                                                                                style: HalftoneType.mono(h.ink,
                                                                                    size: 14, weight: FontWeight.w600)),
                                                                            TextSpan(
                                                                                text:
                                                                                    ' ${L10n.current.following.toLowerCase()}',
                                                                                style: metadataTextStyle)
                                                                          ])),
                                                                          const SizedBox(
                                                                            width: 8,
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    )),
                                                              if (user.followersCount != null)
                                                                InkWell(
                                                                    onTap: () => Navigator.of(context).push(
                                                                        MaterialPageRoute(
                                                                            builder: ((context) => ProfileFollows(
                                                                                user: user, type: 'followers')))),
                                                                    child: Padding(
                                                                      padding: const EdgeInsets.symmetric(
                                                                          vertical: 2, horizontal: 0),
                                                                      child: Row(
                                                                        crossAxisAlignment: CrossAxisAlignment.center,
                                                                        children: [
                                                                          HalftoneIcon(Icons.person,
                                                                              size: 12,
                                                                              color: h.mute),
                                                                          const SizedBox(width: 4),
                                                                          Text.rich(TextSpan(children: [
                                                                            TextSpan(
                                                                                text: numberFormat.format(
                                                                                    widget.profile.user.followersCount),
                                                                                style: HalftoneType.mono(h.ink,
                                                                                    size: 14, weight: FontWeight.w600)),
                                                                            TextSpan(
                                                                                text:
                                                                                    ' ${L10n.current.followers.toLowerCase()}',
                                                                                style: metadataTextStyle)
                                                                          ])),
                                                                        ],
                                                                      ),
                                                                    )),
                                                            ],
                                                          )))
                                                ]),
                                          ),
                                    ],
                                  )),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          alignment: Alignment.topRight,
                          margin: EdgeInsets.fromLTRB(128, profileActionsTop, 16, 16),
                          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                            FollowButton(
                              subscription: UserSubscription.fromUser(user),
                              color: h.ink,
                            ),
                            IconButton(
                              icon: HalftoneIcon(Icons.search, semanticLabel: L10n.of(context).search),
                              color: h.ink,
                              onPressed: () => Navigator.pushNamed(context, routeSearch,
                                  arguments: SearchArguments(SearchTab.latest,
                                      focusInputOnOpen: true, query: 'from:@${(user.screenName!)} ')),
                            ),
                            // Round 11: dots arc out of the icon when it is pressed
                            HShareArcButton(
                              icon: HalftoneIcon(
                                Icons.share,
                                color: h.ink,
                                semanticLabel: L10n.of(context).share,
                              ),
                              onPressed: () =>
                                  SharePlus.instance.share(ShareParams(text: "$shareBaseUrl/${user.screenName}")),
                            ),
                          ]),
                        ),
                        Container(
                          alignment: Alignment.topLeft,
                          margin: EdgeInsets.fromLTRB(16, profileImageTop, 16, 16),
                          // `.av.xl`: a square avatar framed by a 5px page-coloured ring
                          child: Container(
                            width: 100,
                            height: 100,
                            color: h.bg,
                            alignment: Alignment.center,
                            child: Semantics(
                              button: true,
                              label: L10n.of(context).profile_picture,
                              child: GestureDetector(
                                // Round 11: printed in by a dot screen rolling down it when the profile opens
                                child: HPressScale(
                                    child: HalftoneAvatarReveal(
                                        size: 90, child: UserAvatar(uri: user.profileImageUrlHttps, size: 90))),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          TweetMediaView(
                                              initialIndex: 0,
                                              media: [createMediaFromUrl(user.profileImageUrlHttps?.replaceAll("_normal", "_400x400"), null)],
                                              username: user.screenName ?? "Unknown",
                                              tweetMedia: false),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        )
                      ]),
                    ),
                  ))
            ];
          },
          body: MultiProvider(
            providers: [
              ChangeNotifierProvider<TweetContextState>(
                  create: (_) => TweetContextState(prefs.get(optionTweetsHideSensitive)))
            ],
            child: TabBarView(
              controller: _tabController,
              children: [
                _postsOrProtected(ProfileTweets(
                    user: user,
                    type: 'profile',
                    includeReplies: false,
                    pinnedTweets: widget.profile.pinnedTweets,
                    pref: prefs)),
                _postsOrProtected(ProfileTweets(
                    user: user,
                    type: 'profile',
                    includeReplies: true,
                    pinnedTweets: widget.profile.pinnedTweets,
                    pref: prefs)),
                _postsOrProtected(ProfileMediaGrid(user: user, pref: prefs, kind: _mediaKind)),
                ProfileSaved(user: user),
              ],
            ),
          ),
        ),

        // If we haven't resized the description widget yet, display an overlay container so we don't see the resize
        // TODO: This flickers
        AnimatedSwitcher(
          duration: Halftone.duration(context, HalftoneDurations.quick),
          child: headerResized
              ? Container(key: const Key('loaded'))
              : Container(
                  key: const Key('waiting'),
                  height: double.infinity,
                  color: theme.colorScheme.surface,
                ),
        )
      ]),
      floatingActionButton: _showBackToTopButton == false
          ? null
          : FloatingActionButton(
              onPressed: _scrollToTop,
              child: HalftoneIcon(Icons.arrow_upward, semanticLabel: L10n.of(context).scroll_to_top),
            ),
    );
  }
}

class TweetContextState extends ChangeNotifier {
  bool hideSensitive;

  TweetContextState(this.hideSensitive);

  void setHideSensitive(bool value) {
    hideSensitive = value;
    notifyListeners();
  }
}
