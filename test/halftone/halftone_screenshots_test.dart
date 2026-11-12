// Renders the key Halftone screens to PNG (HALFTONE_SHOTS=<dir> flutter test test/halftone).
// Without HALFTONE_SHOTS the screens are still built and checked for layout errors.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dart_twitter_api/twitter_api.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:quax/article/article.dart';
import 'package:quax/constants.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/home/_saved.dart';
import 'package:quax/onboarding/_steps.dart';
import 'package:quax/space/space.dart';
import 'package:quax/space/space_card.dart';
import 'package:quax/space/space_model.dart';
import 'package:quax/space/space_screen.dart';
import 'package:quax/onboarding/onboarding_model.dart';
import 'package:quax/saved/liked_tweet_model.dart';
import 'package:quax/saved/saved_tweet_folder_model.dart';
import 'package:quax/saved/saved_tweet_model.dart';
import 'package:quax/settings/settings.dart';
import 'package:quax/settings/_general.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/trends/trends_model.dart';
import 'package:quax/trends/trends_screen.dart';
import 'package:quax/tweet/_media.dart';
import 'package:quax/client/client.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/group/_feed_shell.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/home/_feed.dart';
import 'package:quax/home/home_screen.dart';
import 'package:quax/main.dart' show setTimeagoLocales;
import 'package:quax/profile/profile.dart';
import 'package:quax/status.dart';
import 'package:quax/tweet/conversation.dart';

import '../fixture_client.dart';
import '../pump_route.dart' show mockOfX;
import '../space/recorded_spaces.dart';
import '../tweet/pump_tweets.dart' show pumpUntilLoaded;
import '../fixtures.dart';
import 'shot_harness.dart';

int _counter = 0;

List<TweetChain> homeChains() => Twitter.createTimelineChains(
        fixture('HomeTimeline', 'vars-2a4d9c', unstable: true).body,
        'tweet',
        const [],
        false,
        true,
        true,
        () => _counter,
        () => _counter++)
    .chains;

/// The Home tab as the app lays it out: the large title collapsing into the
/// bar, the sticky following / for-you tabs, the recorded home timeline.
class _HomeFeedShot extends StatefulWidget {
  final List<TweetChain> chains;

  const _HomeFeedShot(this.chains);

  @override
  State<_HomeFeedShot> createState() => _HomeFeedShotState();
}

class _HomeFeedShotState extends State<_HomeFeedShot> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) => ScaffoldWithBottomNavigation(
        pages: defaultHomePages,
        prefs: PrefService.of(context, listen: false),
        initialPage: 0,
        builder: (controllers, focusNodes) => [
          GroupFeedShell(
            scrollController: controllers[0]!,
            groupId: '-1',
            title: L10n.of(context).home,
            titleBuilder: (context) => const SizedBox(),
            tabs: HalftoneTabs(
              controller: _tabs,
              tabs: feedTabs.map((e) => Tab(height: 44, text: e.titleBuilder(context))).toList(),
            ),
            actionsBuilder: (context) => [
              IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert, size: 22)),
              IconButton(onPressed: () {}, icon: const HIconAlias()),
            ],
            bodyBuilder: (context) => ListView(
              padding: EdgeInsets.zero,
              children: widget.chains
                  .take(8)
                  .map((chain) => TweetConversation(
                      id: chain.id, username: null, isPinned: chain.isPinned, tweets: chain.tweets))
                  .toList(),
            ),
          ),
          for (final p in defaultHomePages.skip(1)) Center(child: Text(p.id)),
        ],
      ),
    );
  }
}

/// A refresh glyph, used in the shot's bar actions.
class HIconAlias extends StatelessWidget {
  const HIconAlias({super.key});

  @override
  Widget build(BuildContext context) => const Icon(Icons.refresh, size: 22);
}

Widget routed(Widget screen, Object arguments) => Navigator(
      onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => screen, settings: RouteSettings(arguments: arguments)),
    );

/// [screen] pushed over a root page, as the app opens it, so its bar shows the back button.
Widget pushed(Widget screen, [Object? arguments]) => Navigator(
      onGenerateInitialRoutes: (_, _) => [
        MaterialPageRoute(builder: (_) => const Scaffold()),
        MaterialPageRoute(builder: (_) => screen, settings: RouteSettings(arguments: arguments)),
      ],
    );

/// The variables files of the recorded home timelines.
List<String> _recordedHomeTimelines() =>
    (Directory('test/fixtures/HomeTimeline').listSync().map((f) => f.uri.pathSegments.last.replaceAll('.json', '')).toList()
      ..sort());

/// Every tweet of the recorded home timelines, threads flattened.
List<TweetWithCard> allHomeTweets(String vars) => Twitter.createTimelineChains(
        fixture('HomeTimeline', vars, unstable: true).body,
        'tweet',
        const [],
        false,
        true,
        true,
        () => _counter,
        () => _counter++)
    .chains
    .expand((c) => c.tweets)
    .toList();

/// Answers nothing, so a screen opened with a preview keeps showing it.
class _PendingClient extends AbstractTwitterClient {
  const _PendingClient();

  @override
  Future<http.Response> get(Uri uri, {Map<String, String>? headers, Duration? timeout}) =>
      Completer<http.Response>().future;

  @override
  Future<http.Response> post(Uri uri,
          {Map<String, String>? headers, dynamic body, Encoding? encoding, Duration? timeout}) =>
      Completer<http.Response>().future;

  @override
  Future<http.Response> multipartRequest(Uri uri,
          {List<http.MultipartFile>? files, Map<String, String>? headers, Duration? timeout}) =>
      Completer<http.Response>().future;
}

/// Trends as the v1.1 endpoint returns them. The endpoint has no recorded fixture, so the shot uses sample topics.
class _ShotTrendsModel extends TrendsModel {
  _ShotTrendsModel(super.userTrendLocationModel);

  @override
  Future<void> loadTrends() async {
    Trend t(String name, int? volume) => Trend()
      ..name = name
      ..query = Uri.encodeQueryComponent(name)
      ..tweetVolume = volume;
    update([
      Trends()
        ..trends = [
          t('#FlutterDev', 48200),
          t('Dart 3.12', 12900),
          t('#Impeller', 8400),
          t('Material 3 Expressive', 23100),
          t('#AndroidDev', 61700),
          t('Kotlin Multiplatform', null),
          t('#OpenSource', 30400),
          t('Hot reload', 5600),
          t('#100DaysOfCode', 77300),
          t('Wasm GC', null),
          t('#Halftone', 1200),
        ]
    ]);
  }
}

class _ShotSavedModel extends SavedTweetModel {
  final List<SavedTweet> saved;

  _ShotSavedModel(this.saved);

  @override
  Future<void> listSavedTweets() async => update(saved, force: true);

  @override
  Future<void> refreshSavedTweets() async => update(saved, force: true);
}

class _ShotFolderModel extends SavedTweetFolderModel {
  @override
  Future<void> listFolders() async => update([
        SavedTweetFolder(id: 'f-flutter', name: 'Flutter', position: 0, createdAt: DateTime(2026, 1, 2)),
        SavedTweetFolder(id: 'f-read', name: '稍后读', position: 1, createdAt: DateTime(2026, 1, 3)),
      ], force: true);
}

class _ShotLikedModel extends LikedTweetModel {
  @override
  Future<void> listLikedTweets() async => update([], force: true);
}

/// A long-form article body in X's content_state shape. No recorded fixture carries an article body (the timeline
/// only has its title and preview), so the paragraphs are sample text.
Map<String, dynamic> sampleArticle(String title, String preview) => {
      'title': title,
      'preview_text': preview,
      'content_state': {
        'entityMap': [],
        'blocks': [
          {'type': 'unstyled', 'text': preview, 'inlineStyleRanges': [], 'entityRanges': []},
          {'type': 'header-two', 'text': 'Start from a screenshot', 'inlineStyleRanges': [], 'entityRanges': []},
          {
            'type': 'unstyled',
            'text': 'Ask the agent to render the screen it changed, then look at the picture before reading the diff. '
                'Overflow, clipped labels and low contrast are obvious in an image and easy to miss in code.',
            'inlineStyleRanges': [
              {'offset': 0, 'length': 46, 'style': 'Bold'}
            ],
            'entityRanges': []
          },
          {'type': 'blockquote', 'text': 'If you did not look at it, it is not verified.', 'inlineStyleRanges': [], 'entityRanges': []},
          {'type': 'header-two', 'text': 'Then check both platforms', 'inlineStyleRanges': [], 'entityRanges': []},
          {'type': 'unordered-list-item', 'text': 'Golden tests for the layout', 'inlineStyleRanges': [], 'entityRanges': []},
          {'type': 'unordered-list-item', 'text': 'A real device for gestures and motion', 'inlineStyleRanges': [], 'entityRanges': []},
          {'type': 'unordered-list-item', 'text': 'Dark mode and large text', 'inlineStyleRanges': [], 'entityRanges': []},
        ],
      },
      'media_entities': [],
    };

void main() {
  setUpAll(() async {
    HttpOverrides.global = ShotImageHttpOverrides();
    await loadShotFonts();
    setTimeagoLocales();
  });

  // Layout overflows from images that never decode in tests are not what this checks
  void ignoreImageErrors() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.exceptionAsString();
      if (text.contains('Unable to load asset') || text.contains('HTTP request failed')) return;
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
  }

  testWidgets('01 home feed, light', (tester) async {
    ignoreImageErrors();
    await pumpShotApp(tester, _HomeFeedShot(homeChains()));
    await settleShot(tester);
    await saveShot(tester, '01_home_feed_light');
  });

  testWidgets('02 home feed collapsed, dark', (tester) async {
    ignoreImageErrors();
    await pumpShotApp(tester, _HomeFeedShot(homeChains()), brightness: Brightness.dark);
    await settleShot(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await settleShot(tester, frames: 8);
    await saveShot(tester, '02_home_feed_dark_collapsed');
  });

  testWidgets('03 tweet detail', (tester) async {
    ignoreImageErrors();
    Twitter.client = FixtureTwitterClient({'TweetDetail': fixture('TweetDetail', '2026390853309063292')});
    await pumpShotApp(
        tester,
        pushed(const StatusScreen(),
            StatusScreenArguments(id: '2026390853309063292', username: 'FlutterDev', tweetOpened: true)));
    await settleShot(tester);
    expect(find.byType(HalftoneBackButton), findsOneWidget, reason: 'An opened post should lead back');
    expect(find.text(L10n.current.tweets), findsWidgets, reason: 'The bar should name the page');
    // Brings the stamp and the stats rows of the opened post into view, under the bar
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -760));
    await settleShot(tester, frames: 8);
    await saveShot(tester, '03_tweet_detail');
  });

  testWidgets('04 profile', (tester) async {
    ignoreImageErrors();
    Twitter.client = FixtureTwitterClient({
      'UserByScreenName': fixture('UserByScreenName', 'flutterdev', unstable: true),
      'UserOriginalsTimeline': fixturesOf('UserOriginalsTimeline').first,
    });
    await pumpShotApp(tester, routed(const ProfileScreen(), ProfileScreenArguments.fromScreenName('FlutterDev', null)));
    await settleShot(tester);
    await saveShot(tester, '04_profile');
  });

  testWidgets('05 search and trends', (tester) async {
    ignoreImageErrors();
    await pumpShotApp(
        tester,
        Builder(
            builder: (context) => MultiProvider(providers: [
                  Provider(create: (_) => UserTrendLocationModel(PrefService.of(context, listen: false))),
                  Provider<TrendsModel>(create: (context) => _ShotTrendsModel(context.read<UserTrendLocationModel>())),
                  Provider(create: (_) => TrendLocationsModel()),
                ], child: TrendsScreen(scrollController: ScrollController(), focusNode: FocusNode()))),
        prefs: {
          optionUserTrendsLocations: jsonEncode({
            'active': {'name': 'Worldwide', 'woeid': 1},
            'locations': [
              {'name': 'Worldwide', 'woeid': 1},
              {'name': 'Tokyo', 'woeid': 1118370},
            ]
          }),
        });
    await settleShot(tester);
    await saveShot(tester, '05_search_trends');
  });

  testWidgets('06 settings', (tester) async {
    ignoreImageErrors();
    PackageInfo.setMockInitialValues(
        appName: 'QuaX', packageName: 'org.quax.halftone', version: '4.20.1', buildNumber: '420', buildSignature: '');
    await pumpShotApp(tester, const SettingsScreen());
    await settleShot(tester);
    await saveShot(tester, '06_settings');
  });

  testWidgets('07 saved', (tester) async {
    ignoreImageErrors();
    final tweets = allHomeTweets('vars-2a4d9c').where((t) => t.idStr != null).take(6).toList();
    final saved = [
      for (final (i, t) in tweets.indexed)
        SavedTweet(
            id: t.idStr!,
            user: t.user?.idStr,
            content: jsonEncode(t.toJson()),
            folderId: i.isEven ? 'f-flutter' : null),
    ];
    await pumpShotApp(
        tester,
        MultiProvider(providers: [
          Provider<SavedTweetModel>(create: (_) => _ShotSavedModel(saved)),
          Provider<SavedTweetFolderModel>(create: (_) => _ShotFolderModel()),
          Provider<LikedTweetModel>(create: (_) => _ShotLikedModel()),
        ], child: Scaffold(body: SavedScreen(scrollController: ScrollController()))));
    await settleShot(tester);
    await saveShot(tester, '07_saved');
  });

  testWidgets('08 media viewer', (tester) async {
    ignoreImageErrors();
    // The first recorded post with several photos (the recordings change with each upstream refresh)
    final tweet = _recordedHomeTimelines().expand(allHomeTweets).firstWhere(
        (t) => (t.extendedEntities?.media ?? const []).where((m) => m.type == 'photo').length > 1);
    await pumpShotApp(
        tester,
        pushed(TweetMediaView(
            initialIndex: 1,
            media: tweet.extendedEntities!.media!,
            username: tweet.user!.screenName!,
            tweetId: tweet.idStr)));
    await settleShot(tester);
    await saveShot(tester, '08_media_viewer');
  });

  testWidgets('09 share sheet', (tester) async {
    ignoreImageErrors();
    Twitter.client = FixtureTwitterClient({'TweetDetail': fixture('TweetDetail', '2026390853309063292')});
    await pumpShotApp(
        tester,
        pushed(const StatusScreen(),
            StatusScreenArguments(id: '2026390853309063292', username: 'FlutterDev', tweetOpened: true)));
    await settleShot(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -760));
    await settleShot(tester, frames: 8);
    // The share action of the opened post, spread across the detail action row
    await tester.tap(find.byIcon(Icons.share).hitTestable().first);
    await settleShot(tester, frames: 10);
    expect(find.text(L10n.current.share_tweet_link), findsOneWidget, reason: 'The share sheet should be open');
    await saveShot(tester, '09_share_sheet');
  });

  testWidgets('10 article reader', (tester) async {
    ignoreImageErrors();
    Twitter.client = const _PendingClient();
    // The recorded article sits in a quoted post
    final tweet = _recordedHomeTimelines()
        .expand(allHomeTweets)
        .expand((t) => [t, ?t.quotedStatusWithCard, ?t.retweetedStatusWithCard])
        .firstWhere((t) => t.article != null);
    tweet.article =
        Article.fromGraphqlJson(sampleArticle(tweet.article!.title, tweet.article!.previewText), tweet.idStr!, 'x');
    await pumpShotApp(
        tester,
        pushed(
            const StatusScreen(),
            StatusScreenArguments(
                id: tweet.idStr!, username: tweet.user?.screenName, tweetOpened: true, initialTweet: tweet)));
    await settleShot(tester);
    await saveShot(tester, '10_article_reader');
  });

  testWidgets('11 onboarding login', (tester) async {
    ignoreImageErrors();
    final model = OnboardingModel()
      ..goTo(OnboardingStep.theme)
      ..goTo(OnboardingStep.login);
    addTearDown(model.destroy);
    await pumpShotApp(tester, LoginStep(model: model, logIn: () async => null, logOut: (_) async {}));
    await settleShot(tester);
    await saveShot(tester, '11_onboarding_login');
  });

  // The welcome step on a small phone (320x568 dp) and a common one (360x800 dp): the drawing above the caption,
  // never over it
  for (final (name, width, height) in [('small', 960.0, 1704.0), ('360dp', 1080.0, 2400.0)]) {
    testWidgets('14 onboarding welcome $name', (tester) async {
      ignoreImageErrors();
      final model = OnboardingModel();
      addTearDown(model.destroy);
      await pumpShotApp(tester, WelcomeStep(model: model, importBackup: () async => false));
      tester.view.physicalSize = ui.Size(width, height);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await settleShot(tester);
      await saveShot(tester, '14_onboarding_welcome_$name');
    });
  }

  testWidgets('15 space cards', (tester) async {
    ignoreImageErrors();
    Twitter.client = mockOfX();
    addTearDown(SpaceModel.forgetKnownSpaces);
    final spaces = [
      for (final where in [isLive, hasPlayableRecording, hasNoRecording])
        if (fixturesOf('AudioSpaceById').any((r) => (Space.fromGraphql(r.body) != null) && where(Space.fromGraphql(r.body)!)))
          spaceOf(recordedSpace(where)),
    ];
    await pumpShotApp(
        tester,
        Scaffold(
          appBar: const HalftoneAppBar(title: 'Spaces'),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              for (final space in spaces) Padding(padding: const EdgeInsets.only(bottom: 16), child: SpaceCard(id: space.id)),
            ],
          ),
        ));
    await pumpUntilLoaded(tester);
    await settleShot(tester);
    await saveShot(tester, '15_space_cards');
  });

  testWidgets('16 space screen', (tester) async {
    ignoreImageErrors();
    Twitter.client = mockOfX();
    addTearDown(SpaceModel.forgetKnownSpaces);
    final space = spaceOf(recordedSpace(hasNoRecording));
    await pumpShotApp(
        tester,
        Navigator(
          onGenerateInitialRoutes: (_, _) => [
            MaterialPageRoute(
                settings: RouteSettings(name: routeSpace, arguments: SpaceScreenArguments(space.id)),
                builder: (_) => const SpaceScreen()),
          ],
        ));
    await pumpUntilLoaded(tester);
    await settleShot(tester);
    await saveShot(tester, '16_space_screen');
  });

  const generalPrefs = {
    optionShouldCheckForUpdates: true,
    optionConfirmClose: false,
    optionOpenLinksInEmbeddedBrowser: true,
    optionDisableScreenshots: false,
    optionHomeDefaultFeedTab: 'following',
    optionHomeInitialTab: 'feed',
    optionShareBaseUrl: 'https://x.com',
  };

  testWidgets('12 settings, general', (tester) async {
    ignoreImageErrors();
    await pumpShotApp(tester, pushed(const SettingsGeneralFragment()), prefs: generalPrefs);
    await settleShot(tester);
    expect(find.byType(HalftoneSwitch), findsNWidgets(4), reason: 'The general page should show its four switches');
    expect(find.byType(HalftoneSettingsGroup), findsNWidgets(2));
    await saveShot(tester, '12_settings_general');
  });

  testWidgets('13 settings, choice sheet', (tester) async {
    ignoreImageErrors();
    await pumpShotApp(tester, pushed(const SettingsGeneralFragment()), prefs: generalPrefs);
    await settleShot(tester);
    await tester.tap(find.text(L10n.current.default_feed_tab));
    await settleShot(tester, frames: 10);
    expect(find.byType(HalftoneRadioMark), findsNWidgets(2), reason: 'The sheet should offer both feed tabs');
    await saveShot(tester, '13_settings_choice_sheet');
  });
}
