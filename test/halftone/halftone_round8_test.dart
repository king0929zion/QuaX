// Round 8: the screens and states added or reworked in this round, checked and (with HALFTONE_SHOTS) drawn to PNG:
// the mute filter page, a feed with a muted post, the new-posts tag, the long-press menu of a photo, the scheduled
// dark mode, the feed skeleton, the empty state, the line spacing and haptics settings.
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quax/client/client.dart';
import 'package:pref/pref.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/group/feed_refresh_controller.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/halftone/states.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/main.dart' show setTimeagoLocales;
import 'package:quax/settings/_accessibility.dart';
import 'package:quax/settings/_mute.dart';
import 'package:quax/settings/_theme.dart';
import 'package:quax/tweet/_media.dart';
import 'package:quax/tweet/muted_chain.dart';
import 'package:quax/tweet/new_posts_pill.dart';
import 'package:quax/tweet/paginated_tweet_list.dart';
import 'package:quax/ui/errors.dart';

import '../fixtures.dart';
import 'shot_harness.dart';

int _counter = 0;

List<TweetChain> _chains(String vars) => Twitter.createTimelineChains(
        fixture('HomeTimeline', vars, unstable: true).body,
        'tweet',
        const [],
        false,
        true,
        true,
        () => _counter,
        () => _counter++)
    .chains;

List<String> _recordedHomeTimelines() =>
    (Directory('test/fixtures/HomeTimeline').listSync().map((f) => f.uri.pathSegments.last.replaceAll('.json', '')).toList()
      ..sort());

/// [screen] pushed over a root page, so its bar shows the back button.
Widget _pushed(Widget screen) => Navigator(
      onGenerateInitialRoutes: (_, _) => [
        MaterialPageRoute(builder: (_) => const Scaffold()),
        MaterialPageRoute(builder: (_) => screen),
      ],
    );

const _feedTexts = (
  firstError: 'Unable to load',
  nextError: 'Unable to load more',
  empty: 'Nothing here',
);

/// A feed of recorded posts, refreshable from the app bar through [refresh].
Widget _feed(TweetFeedController feed, TweetPageLoader load, FeedRefreshController refresh) => Provider.value(
      value: refresh,
      child: Scaffold(
        appBar: const HalftoneAppBar(title: '关注', showBack: false),
        body: PaginatedTweetList(
          feed: feed,
          loadPage: load,
          username: null,
          onRefresh: () async {},
          firstPageErrorPrefix: (l10n) => _feedTexts.firstError,
          newPageErrorPrefix: (l10n) => _feedTexts.nextError,
          emptyMessage: _feedTexts.empty,
        ),
      ),
    );

void main() {
  setUpAll(() async {
    HttpOverrides.global = ShotImageHttpOverrides();
    await loadShotFonts();
    setTimeagoLocales();
  });

  setUp(() {
    // Haptics and the clipboard have no platform in tests
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    HalftoneHaptics.enabled = true;
  });

  void ignoreImageErrors() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.exceptionAsString();
      if (text.contains('Unable to load asset') || text.contains('HTTP request failed')) return;
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
  }

  const muted = {
    optionMutedWords: '剧透\nGiveaway\ncrypto',
    optionMutedAccounts: 'spam_bot\nNoisyAccount',
  };

  Future<void> openMuteSettings(WidgetTester tester, {Brightness brightness = Brightness.light}) async {
    await pumpShotApp(tester, _pushed(const SettingsMuteFragment()), prefs: muted, brightness: brightness);
    await settleShot(tester);
  }

  testWidgets('27 mute settings', (tester) async {
    ignoreImageErrors();
    await openMuteSettings(tester);
    expect(find.text('剧透'), findsOneWidget);
    expect(find.text('@spam_bot'), findsOneWidget, reason: 'Accounts should show with their @');
    await saveShot(tester, '27_mute_settings');

    // Adding a word puts it first; removing one takes it away
    await tester.enterText(find.byType(TextField).first, '  Spoiler ');
    await tester.pump();
    await tester.tap(find.byTooltip('添加').first);
    await settleShot(tester, frames: 4);
    expect(find.text('Spoiler'), findsOneWidget, reason: 'The word should be added, trimmed');
    expect(tester.getTopLeft(find.text('Spoiler')).dy, lessThan(tester.getTopLeft(find.text('剧透')).dy),
        reason: 'A new word goes first');
    await tester.tap(find.byTooltip('移除 剧透'));
    await settleShot(tester, frames: 4);
    expect(find.text('剧透'), findsNothing, reason: 'The word should be removed');

    // An account typed as a link is stored as its handle
    await tester.enterText(find.byType(TextField).last, 'https://x.com/SomeOne');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settleShot(tester, frames: 4);
    expect(find.text('@SomeOne'), findsOneWidget);
  });

  testWidgets('35 mute settings, dark, every target 48dp', (tester) async {
    ignoreImageErrors();
    await openMuteSettings(tester, brightness: Brightness.dark);
    for (final button in find.byType(IconButton).evaluate()) {
      final size = tester.getSize(find.byWidget(button.widget));
      expect(size.height, greaterThanOrEqualTo(48), reason: 'Every button should be a 48dp touch target');
    }
    await saveShot(tester, '35_mute_settings_dark');
  });

  testWidgets('28 feed with a muted post', (tester) async {
    ignoreImageErrors();
    final chains = _chains('vars-2a4d9c');
    final handle = chains[1].tweets.first.user!.screenName!;
    final feed = TweetFeedController();
    addTearDown(feed.dispose);
    await pumpShotApp(
        tester,
        _feed(feed, (cursor) async => (chains: chains.take(8).toList(), nextCursor: null), FeedRefreshController()),
        prefs: {optionMutedAccounts: handle, optionMutedWords: ''});
    await settleShot(tester);
    expect(find.byType(MutedChainRow), findsWidgets, reason: 'The posts of the muted account should be folded');
    expect(find.textContaining('@$handle'), findsWidgets, reason: 'The row should say which account muted it');
    await saveShot(tester, '28_feed_muted');
  });

  testWidgets('29 new posts after a refresh, scrolled down', (tester) async {
    ignoreImageErrors();
    final seen = <String>{};
    final chains = _recordedHomeTimelines().expand(_chains).where((c) => seen.add(c.id)).toList();
    final older = chains.skip(3).take(20).toList();
    var loaded = older;
    final feed = TweetFeedController();
    final refresh = FeedRefreshController();
    addTearDown(feed.dispose);
    await pumpShotApp(tester, _feed(feed, (cursor) async => (chains: loaded, nextCursor: null), refresh));
    await settleShot(tester);
    expect(find.byKey(const ValueKey('new-posts-pill')).hitTestable(), findsNothing,
        reason: 'Nothing new at first, at the top');

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2400));
    await settleShot(tester, frames: 6);

    // Three newer posts arrive with the refresh from the app bar
    loaded = [...chains.take(3), ...older];
    unawaited(refresh.refresh());
    await settleShot(tester, frames: 20);
    final pill = find.byKey(const ValueKey('new-posts-pill'));
    expect(find.text('3 条新推文'), findsOneWidget, reason: 'The tag should count the posts above the ones being read');
    expect(tester.getSize(find.byType(NewPostsPill)).height, greaterThanOrEqualTo(48));
    await saveShot(tester, '29_new_posts_pill');

    await tester.tap(pill);
    await settleShot(tester, frames: 25);
    expect(find.text('3 条新推文'), findsNothing, reason: 'Going up should hide the tag');
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(scrollable.position.pixels, scrollable.position.minScrollExtent, reason: 'The tag should go back to the top');
  });

  testWidgets('30 media viewer, long press', (tester) async {
    ignoreImageErrors();
    final tweet = _recordedHomeTimelines().expand(_chains).expand((c) => c.tweets).firstWhere(
        (t) => (t.extendedEntities?.media ?? const []).any((m) => m.type == 'photo'));
    final photos = tweet.extendedEntities!.media!.where((m) => m.type == 'photo').toList();
    await pumpShotApp(
        tester,
        _pushed(TweetMediaView(
            initialIndex: 0, media: photos, username: tweet.user!.screenName!, tweetId: tweet.idStr)));
    await settleShot(tester);
    await tester.longPress(find.byKey(const ValueKey('media-long-press-0')));
    await settleShot(tester, frames: 10);
    for (final label in ['保存图片', '分享图片', '复制图片链接', '在浏览器中打开']) {
      expect(find.text(label), findsOneWidget, reason: 'The menu should offer "$label"');
    }
    await saveShot(tester, '30_media_long_press');

    await tester.tap(find.text('复制图片链接'));
    await settleShot(tester, frames: 6);
    expect(find.text('在浏览器中打开'), findsNothing, reason: 'Choosing an action should close the menu');
  });

  testWidgets('31 theme, scheduled dark mode', (tester) async {
    ignoreImageErrors();
    await pumpShotApp(tester, _pushed(const SettingsThemeFragment()),
        prefs: {optionThemeMode: 'system', optionThemeColor: 'accent', optionThemeDarkFrom: 22, optionThemeDarkUntil: 7});
    await settleShot(tester);
    expect(find.text('22:00'), findsNothing, reason: 'The hours only show with the scheduled mode');

    await tester.tap(find.text(L10n.current.theme_mode));
    await settleShot(tester, frames: 10);
    await tester.tap(find.text('定时'));
    await settleShot(tester, frames: 10);
    expect(find.text('22:00'), findsOneWidget, reason: 'The start hour should show');
    expect(find.text('07:00'), findsOneWidget, reason: 'The end hour should show');
    await saveShot(tester, '31_theme_scheduled');
  });

  testWidgets('32 feed skeleton', (tester) async {
    ignoreImageErrors();
    final feed = TweetFeedController();
    addTearDown(feed.dispose);
    final never = Completer<TweetPageResult>();
    await pumpShotApp(tester, _feed(feed, (cursor) => never.future, FeedRefreshController()));
    await settleShot(tester, frames: 4);
    expect(find.byType(HalftoneTweetSkeleton), findsOneWidget, reason: 'A feed should show its shape while it loads');
    expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'No round spinner in Halftone');
    await saveShot(tester, '32_feed_skeleton');
  });

  testWidgets('33 empty state, dark', (tester) async {
    ignoreImageErrors();
    await pumpShotApp(
        tester,
        _pushed(Scaffold(
          appBar: const HalftoneAppBar(title: '@someone'),
          body: EmojiErrorWidget(
            emoji: '🍆🙈🍆',
            message: '可能含有敏感内容',
            errorMessage: '此账号可能包含敏感内容。要显示其推文，请关闭“隐藏敏感推文”。',
            onRetry: () async {},
            retryText: '仍然显示',
          ),
        )),
        brightness: Brightness.dark);
    await settleShot(tester);
    expect(find.byType(FilledButton), findsOneWidget, reason: 'The retry should be the square filled button');
    expect(find.byType(OutlinedButton), findsOneWidget, reason: 'Back should be the outlined button');
    expect(tester.getSize(find.ancestor(of: find.text('🍆🙈🍆'), matching: find.byType(DecoratedBox)).first).width,
        lessThan(200), reason: 'The box should hug the symbol, not span the page');
    await saveShot(tester, '33_empty_state_dark');
  });

  testWidgets('34 accessibility: line spacing and haptics', (tester) async {
    ignoreImageErrors();
    await pumpShotApp(tester, _pushed(const SettingsAccessibilityFragment()),
        prefs: {optionTextScaleFactor: 1.1, optionTweetsLineHeight: 'relaxed', optionHaptics: true});
    await settleShot(tester);
    expect(find.text('宽松'), findsOneWidget, reason: 'The row should show the chosen spacing');
    expect(find.text('触感反馈'), findsOneWidget);
    for (final s in find.byType(HalftoneSwitch).evaluate()) {
      final size = tester.getSize(find.byWidget(s.widget));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    await saveShot(tester, '34_accessibility');

    await tester.tap(find.text('触感反馈'));
    await settleShot(tester, frames: 4);
    expect(PrefService.of(tester.element(find.byType(SettingsAccessibilityFragment))).get<bool>(optionHaptics), isFalse,
        reason: 'Tapping the row should turn the haptics off');
  });

  testWidgets('Should announce the loading track to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpShotApp(tester, Scaffold(body: HalftoneLoading.page()));
    await tester.pump();
    expect(find.bySemanticsLabel('加载中'), findsOneWidget, reason: 'Screen readers should hear that the page is loading');
    handle.dispose();
  });
}
