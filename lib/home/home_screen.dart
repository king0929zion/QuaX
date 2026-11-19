import 'dart:async';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/states.dart';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:quax/group/feed_scroll_controller.dart';
import 'package:quax/constants.dart';
import 'package:quax/ui/back_interceptors.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/group/group_screen.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/home/_feed.dart';
import 'package:quax/home/_missing.dart';
import 'package:quax/home/_saved.dart';
import 'package:quax/home/home_model.dart';
import 'package:quax/search/search.dart';
import 'package:quax/subscriptions/subscriptions.dart';
import 'package:quax/trends/trends_screen.dart';
import 'package:quax/ui/errors.dart';

typedef NavigationTitleBuilder = String Function(BuildContext context);

class NavigationPage {
  final String id;
  final NavigationTitleBuilder titleBuilder;
  final Widget icon;
  final Widget selectedIcon;

  NavigationPage(this.id, this.titleBuilder, this.icon, this.selectedIcon);
}

final List<NavigationPage> defaultHomePages = [
  NavigationPage('feed', (c) => L10n.of(c).home, const HIcon(HIcons.home), const HIcon(HIcons.home, strokeWidth: 2.1)),
  NavigationPage(subscriptionsPageId, (c) => L10n.of(c).subscriptions, const HIcon(HIcons.people),
      const HIcon(HIcons.people, strokeWidth: 2.1)),
  NavigationPage('trending', (c) => L10n.of(c).search, const HIcon(HIcons.search),
      const HIcon(HIcons.search, strokeWidth: 2.1)),
  NavigationPage('saved', (c) => L10n.of(c).saved, const HIcon(HIcons.bookmark),
      const HIcon(HIcons.bookmark, filled: true)),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var prefs = PrefService.of(context);
    var model = context.read<HomeModel>();

    return _HomeScreen(prefs: prefs, model: model);
  }
}

class _HomeScreen extends StatefulWidget {
  final BasePrefService prefs;
  final HomeModel model;

  const _HomeScreen({required this.prefs, required this.model});

  @override
  State<_HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<_HomeScreen> {
  int _initialPage = 0;
  List<NavigationPage> _pages = [];

  @override
  void initState() {
    super.initState();

    _buildPages(widget.model.state);
    widget.model.observer(onState: _buildPages);
  }

  void _buildPages(List<HomePage> state) {
    var pages = state.where((element) => element.selected).map((e) => e.page).toList();

    if (widget.prefs.getKeys().contains(optionHomeInitialTab)) {
      _initialPage = max(0, pages.indexWhere((element) => element.id == widget.prefs.get(optionHomeInitialTab)));
    }

    setState(() {
      _pages = pages;
    });
  }

  final trendsFocusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    return ScopedBuilder<HomeModel, List<HomePage>>.transition(
      store: widget.model,
      onError: (_, e) => ScaffoldErrorWidget(
        prefix: (l10n) => l10n.unable_to_load_home_pages,
        error: e,
        stackTrace: null,
        onRetry: () async => await widget.model.resetPages(),
        retryText: L10n.current.reset_home_pages,
      ),
      onLoading: (_) => HalftoneLoading.page(),
      onState: (_, state) {
        return ScaffoldWithBottomNavigation(
          pages: _pages,
          prefs: widget.prefs,
          initialPage: _initialPage,
          builder: (scrollControllers, focusNodes) {
            return List.generate(_pages.length, (index) {
              final page = _pages[index];
              if (page.id.startsWith('group-')) {
                return SubscriptionGroupScreen(
                  scrollController: scrollControllers[index]!,
                  id: page.id.replaceAll('group-', ''),
                  name: '',
                );
              }
              switch (page.id) {
                case 'feed':
                  return FeedScreen(
                    scrollController: scrollControllers[index]!,
                    id: '-1',
                    name: L10n.current.feed,
                  );
                case subscriptionsPageId:
                  return SubscriptionsScreen(
                    scrollController: scrollControllers[index]!,
                  );
                case 'trending':
                  return TrendsScreen(
                    scrollController: scrollControllers[index]!,
                    focusNode: focusNodes[index]!,
                  );
                case 'saved':
                  return SavedScreen(
                    scrollController: scrollControllers[index]!,
                  );
                default:
                  return const MissingScreen();
              }
            });
          },
        );
      },
    );
  }
}

class ScaffoldWithBottomNavigation extends StatefulWidget {
  final List<NavigationPage> pages;
  final BasePrefService prefs;
  final int initialPage;
  final List<Widget> Function(Map<int, FeedScrollController> scrollControllers, Map<int, FocusNode> focusNodes) builder; // changed here

  const ScaffoldWithBottomNavigation(
      {super.key, required this.pages, required this.prefs, required this.initialPage, required this.builder});

  @override
  State<ScaffoldWithBottomNavigation> createState() => _ScaffoldWithBottomNavigationState();
}

class _ScaffoldWithBottomNavigationState extends State<ScaffoldWithBottomNavigation>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  late int _currentPage;
  final Map<int, FeedScrollController> _scrollControllers = {};
  final Map<int, FocusNode> _focusNodes = {};

  void unfocusOtherPages(){
    _focusNodes.forEach((index, focusNode) {
      if(index != _currentPage) {
        focusNode.unfocus();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _showPage(widget.initialPage);
    _pageController = PageController(initialPage: widget.initialPage);
    _fitControllersToPages();
  }

  void _showPage(int index) {
    _currentPage = index;
    context.read<BackInterceptors>().shownPage = widget.pages[index].id;
  }

  void _fitControllersToPages() {
    _fitToPageCount(_scrollControllers, FeedScrollController.new);
    _fitToPageCount(_focusNodes, FocusNode.new);
  }

  void _fitToPageCount<T extends ChangeNotifier>(Map<int, T> byPage, T Function() create) {
    final count = widget.pages.length;
    byPage.keys.where((k) => k >= count).toList().forEach((k) => byPage.remove(k)!.dispose());
    for (int i = 0; i < count; i++) {
      byPage.putIfAbsent(i, create);
    }
  }

  @override
  void didUpdateWidget(covariant ScaffoldWithBottomNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pages.length != oldWidget.pages.length) {
      _fitControllersToPages();
    }
  }

  // `.panel.on{animation:fadeIn .3s}` — the shown page fades in on every tab switch
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: HalftoneDurations.fadeIn, value: 1);

  Future<void> _select(int index) async {
    unawaited(HalftoneHaptics.selection());
    if (index == _currentPage) {
      final tappedId = widget.pages[index].id;
      if (tappedId == "feed" || tappedId.startsWith("group-")) {
        final scrollController = _scrollControllers[_currentPage];
        if (scrollController != null) {
          await scrollController.scrollToTop(animate: true);
        }
      }
      if (tappedId == "trending") {
        _focusNodes[_currentPage]!.requestFocus();
      }
    }
    if (!mounted) return;
    unfocusOtherPages();
    _pageController.jumpToPage(index);
    if (index != _currentPage && !Halftone.reduceMotion(context)) {
      _fade.forward(from: 0);
    }
    // A PageView that just got more pages reports a wrong page after the jump
    setState(() => _showPage(index));
  }

  Widget _drawer(BuildContext context) {
    final l10n = L10n.of(context);
    final h = Halftone.of(context);
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('QuaX', style: HalftoneType.display(h.ink)),
                    const SizedBox(height: 6),
                    Text('HALFTONE', style: HalftoneType.label(h.accent, size: 11, tracking: .06)),
                  ]),
                ),
                const HalftoneMark(size: 36, delay: Duration(milliseconds: 150)),
              ]),
            ),
            Container(height: 2, color: h.ink),
            HalftoneRow(
              leading: const HIcon(HIcons.search),
              title: l10n.search,
              onTap: () => Navigator.pushNamed(context, routeSearch,
                  arguments: SearchArguments(SearchTab.top, focusInputOnOpen: true)),
            ),
            HalftoneRow(
              index: 1,
              leading: const HIcon(HIcons.settings),
              title: l10n.settings,
              onTap: () => Navigator.pushNamed(context, routeSettings),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final showLabels = widget.prefs.get(optionShowNavigationLabels) == true;
    final onFeed = _currentPage < widget.pages.length && widget.pages[_currentPage].id == 'feed';

    return Scaffold(
      drawer: _drawer(context),
      body: HalftoneScrollHide(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _fade, curve: kHalftoneEase),
          child: PageView(
            controller: _pageController,
            onPageChanged: (page) {
              setState(() => _showPage(page));
            },
            children: widget.builder(_scrollControllers, _focusNodes),
          ),
        ),
        builder: (context, hidden) => Positioned(
          right: 16,
          bottom: 20,
          child: AnimatedSwitcher(
            duration: HalftoneDurations.fab,
            switchInCurve: kHalftoneEase,
            transitionBuilder: (child, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: child)),
            child: onFeed
                ? HalftoneFab(
                    key: const ValueKey('fab'),
                    hidden: hidden,
                    tooltip: l10n.search,
                    icon: const HIcon(HIcons.search, strokeWidth: 2),
                    onPressed: () => Navigator.pushNamed(context, routeSearch,
                        arguments: SearchArguments(SearchTab.top, focusInputOnOpen: true)),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
      bottomNavigationBar: HalftoneNavBar(
        selectedIndex: _currentPage,
        count: widget.pages.length,
        navigationBar: NavigationBar(
          selectedIndex: _currentPage,
          labelBehavior: showLabels
              ? NavigationDestinationLabelBehavior.alwaysShow
              : NavigationDestinationLabelBehavior.alwaysHide,
          shadowColor: Colors.transparent,
          backgroundColor: Colors.transparent,
          indicatorColor: Colors.transparent,
          height: showLabels ? 56 : 52,
          destinations: widget.pages
              .map((page) => NavigationDestination(
                    icon: page.icon,
                    selectedIcon: HalftoneNavIcon(page.selectedIcon),
                    label: page.titleBuilder(context),
                  ))
              .toList(),
          onDestinationSelected: _select,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _fade.dispose();
    _pageController.dispose();
    for (final controller in [..._scrollControllers.values, ..._focusNodes.values]) {
      controller.dispose();
    }
    super.dispose();
  }
}
