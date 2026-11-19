// Round 9: motion and the animated drawings. Checks that every new animation runs, ends on its own, and stands
// still when animations are off; checks the Halftone pull to refresh, the dialog and sheet tempo, the one-tap mute of
// an author and the mute filter on replies and profiles. With HALFTONE_SHOTS set, frames are drawn to PNG (36–47).
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/client/client.dart';
import 'package:quax/constants.dart';
import 'package:quax/group/feed_refresh_controller.dart';
import 'package:provider/provider.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/refresh.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/main.dart' show setTimeagoLocales;
import 'package:quax/tweet/_like_button.dart';
import 'package:quax/tweet/conversation.dart';
import 'package:quax/tweet/mute_filter.dart';
import 'package:quax/tweet/muted_chain.dart';
import 'package:quax/tweet/new_posts_pill.dart';
import 'package:quax/tweet/paginated_tweet_list.dart';
import 'package:quax/tweet/tweet_actions.dart';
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

/// [screen] pushed over a root page, so its bar shows the back button.
Widget _pushed(Widget screen) => Navigator(
      onGenerateInitialRoutes: (_, _) => [
        MaterialPageRoute(builder: (_) => const Scaffold()),
        MaterialPageRoute(builder: (_) => screen),
      ],
    );

Widget _stillApp(Widget app) => HalftoneMotion(disabled: true, child: app);

/// A labelled cell of a board of frames.
Widget _cell(String label, Widget child) => Builder(builder: (context) {
      final h = Halftone.of(context);
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(), style: HalftoneType.label(h.mute, size: 10.5)),
          const SizedBox(height: 10),
          child,
        ]),
      );
    });

void main() {
  setUpAll(() async {
    HttpOverrides.global = ShotImageHttpOverrides();
    await loadShotFonts();
    setTimeagoLocales();
  });

  setUp(() {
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

  group('Pull to refresh', () {
    Future<(Completer<void> Function(), List<int>)> pumpList(WidgetTester tester, {bool still = false}) async {
      final calls = <int>[];
      Completer<void>? pending;
      Completer<void> next() => pending ??= Completer<void>();
      await pumpShotApp(
        tester,
        Scaffold(
          appBar: const HalftoneAppBar(title: '关注', showBack: false),
          body: HalftoneRefresh(
            onRefresh: () {
              calls.add(calls.length);
              return next().future;
            },
            child: ListView(children: [
              for (var i = 0; i < 30; i++)
                SizedBox(height: 64, child: Center(child: Text('行 $i'))),
            ]),
          ),
        ),
        aboveApp: still ? _stillApp : null,
      );
      await tester.pump();
      return (next, calls);
    }

    testWidgets('36 should fill the dots as far as pulled, then arm, then refresh', (tester) async {
      final (pending, calls) = await pumpList(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.byType(ListView)));
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(0, 14));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.byKey(const ValueKey('halftone-refresh-tag')), findsOneWidget, reason: 'A pull should show the tag');
      expect(find.text('下拉刷新'), findsOneWidget, reason: 'A short pull asks to keep pulling');
      await saveShot(tester, '36_refresh_pulling');

      for (var i = 0; i < 14; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.text('松开刷新'), findsOneWidget, reason: 'A long enough pull arms the refresh');
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(calls, isNotEmpty, reason: 'Letting go should refresh');
      expect(find.text('正在刷新'), findsOneWidget, reason: 'The tag says it is refreshing');
      expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'No Material spinner');
      expect(find.byType(RefreshProgressIndicator), findsNothing, reason: 'No Material spinner');
      await saveShot(tester, '37_refresh_refreshing');

      pending().complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('halftone-refresh-tag')), findsNothing, reason: 'The tag leaves once done');
    });

    testWidgets('Should refresh from show(), as the app-bar button does', (tester) async {
      final calls = <int>[];
      final key = GlobalKey<HalftoneRefreshState>();
      await pumpShotApp(
          tester,
          Scaffold(
            body: HalftoneRefresh(
              key: key,
              onRefresh: () async => calls.add(1),
              child: ListView(children: const [SizedBox(height: 2000)]),
            ),
          ));
      unawaited(key.currentState!.show());
      await tester.pumpAndSettle();
      expect(calls, [1]);
    });

    testWidgets('Should stand still with animations off', (tester) async {
      final (pending, _) = await pumpList(tester, still: true);
      final gesture = await tester.startGesture(tester.getCenter(find.byType(ListView)));
      for (var i = 0; i < 16; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('正在刷新'), findsOneWidget, reason: 'The label still says what is going on');
      final dots = tester.widget<HalftoneRefreshDots>(find.byType(HalftoneRefreshDots));
      expect(dots.phase, HalftoneRefreshPhase.refreshing);
      final painter = tester.widget<CustomPaint>(
          find.descendant(of: find.byType(HalftoneRefreshDots), matching: find.byType(CustomPaint)));
      expect((painter.painter as dynamic).wave, isNull, reason: 'No wave runs when animations are off');
      pending().complete();
      await tester.pumpAndSettle();
    });
  });

  group('Drawings', () {
    testWidgets('Should loop the empty drawing three times, then rest', (tester) async {
      await pumpShotApp(tester, const Scaffold(body: Center(child: HalftoneEmpty(title: '这里还没有内容'))));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.hasRunningAnimations, isTrue, reason: 'The drawing should move at first');
      await _run(tester, HalftoneDurations.doodleLoop * 3);
      expect(tester.hasRunningAnimations, isFalse, reason: 'It should rest after three loops, not repaint forever');
    });

    testWidgets('Should never start a drawing with animations off', (tester) async {
      await pumpShotApp(
          tester,
          const Scaffold(
            body: Column(children: [
              HalftoneEmptyArt(),
              HalftoneOfflineArt(),
              HalftoneGlitchArt(),
              HalftoneMark(),
              NewPostsPill(visible: true, count: 0, onTap: _noop),
            ]),
          ),
          aboveApp: _stillApp);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse, reason: 'Every drawing should show its last frame at once');
      for (final state in tester.stateList<HalftoneDoodleState>(find.byType(HalftoneDoodle))) {
        expect(state.isMoving, isFalse);
      }
    });

    testWidgets('Should keep the drawings out of screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpShotApp(tester, const Scaffold(body: Center(child: HalftoneEmpty(title: '这里还没有内容'))));
      await tester.pump();
      expect(find.bySemanticsLabel('这里还没有内容'), findsOneWidget);
      expect(find.descendant(of: find.byType(HalftoneDoodle), matching: find.byType(ExcludeSemantics)), findsOneWidget,
          reason: 'A decorative drawing says nothing');
      handle.dispose();
      await _run(tester, HalftoneDurations.doodleLoop * 3);
    });

    testWidgets('38 empty feed', (tester) async {
      ignoreImageErrors();
      final feed = TweetFeedController();
      addTearDown(feed.dispose);
      await pumpShotApp(
        tester,
        Provider<FeedRefreshController>.value(
          value: FeedRefreshController(),
          child: Scaffold(
            appBar: const HalftoneAppBar(title: '列表', showBack: false),
            body: PaginatedTweetList(
              feed: feed,
              loadPage: (cursor) async => (chains: <TweetChain>[], nextCursor: null),
              username: null,
              onRefresh: () async {},
              firstPageErrorPrefix: (l10n) => 'Unable to load',
              newPageErrorPrefix: (l10n) => 'Unable to load more',
              emptyMessage: '这里还没有推文',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.byType(HalftoneEmptyArt), findsOneWidget, reason: 'An empty feed shows the drawing');
      expect(find.text('这里还没有推文'), findsOneWidget);
      await saveShot(tester, '38_empty_feed');
      await _run(tester, HalftoneDurations.doodleLoop * 3);
    });

    testWidgets('39 offline, dark', (tester) async {
      await pumpShotApp(
          tester,
          _pushed(Scaffold(
            appBar: const HalftoneAppBar(title: '关注'),
            body: FullPageErrorWidget(
              error: const SocketException('Failed host lookup: x.com'),
              stackTrace: null,
              prefix: (l10n) => l10n.unable_to_load_the_tweets,
              onRetry: () async {},
            ),
          )),
          brightness: Brightness.dark);
      await tester.pump();
      expect(find.byKey(const ValueKey('offline-art')), findsOneWidget, reason: 'No connection gets the mast');
      await _run(tester, const Duration(seconds: 5));
      expect(tester.hasRunningAnimations, isFalse, reason: 'Two attempts, then still');
      await saveShot(tester, '39_offline_dark');
    });

    testWidgets('40 other error', (tester) async {
      await pumpShotApp(
          tester,
          _pushed(Scaffold(
            appBar: const HalftoneAppBar(title: '@someone'),
            body: FullPageErrorWidget(
              error: Exception('Unexpected response'),
              stackTrace: null,
              prefix: (l10n) => l10n.unable_to_load_the_tweets,
              onRetry: () async {},
            ),
          )));
      await tester.pump();
      expect(find.byKey(const ValueKey('glitch-art')), findsOneWidget, reason: 'Other errors get the slipped screen');
      await tester.pump(const Duration(milliseconds: 650));
      await saveShot(tester, '40_error_glitch');
      await _run(tester, const Duration(seconds: 4));
    });

    testWidgets('41 mark, logo reveal, back to top', (tester) async {
      ignoreImageErrors();
      await pumpShotApp(
          tester,
          Scaffold(
            appBar: const HalftoneAppBar(title: '动效', showBack: false),
            body: ListView(children: [
              _cell('Mark · drawer', const Row(children: [HalftoneMark(size: 56), SizedBox(width: 16), HalftoneMark(size: 36)])),
              _cell(
                  'Logo reveal · onboarding',
                  SizedBox.square(
                    dimension: 96,
                    child: HalftoneLogoReveal(
                        child: ColoredBox(
                            color: const Color(0xFF111110),
                            child: Center(
                                child: Text('Q',
                                    style: HalftoneType.display(const Color(0xFFFFFFFF)).copyWith(fontSize: 56))))),
                  )),
              _cell('Back to top', const Align(alignment: Alignment.centerLeft, child: NewPostsPill(visible: true, count: 0, onTap: _noop))),
              _cell('New posts', const Align(alignment: Alignment.centerLeft, child: NewPostsPill(visible: true, count: 3, onTap: _noop))),
              _cell('Empty', const HalftoneEmptyArt(width: 160)),
            ]),
          ));
      await tester.pump();
      await _run(tester, const Duration(milliseconds: 420));
      expect(find.byType(HalftoneLiftArrow), findsNWidgets(2));
      await saveShot(tester, '41_mark_reveal_lift');
      await _run(tester, const Duration(seconds: 8));
      expect(tester.hasRunningAnimations, isFalse, reason: 'Every drawing rests in the end');
    });
  });

  group('Micro-interactions', () {
    testWidgets('42 like burst, save tick', (tester) async {
      final liked = ValueNotifier(0);
      final saved = ValueNotifier(false);
      await pumpShotApp(
          tester,
          Scaffold(
            appBar: const HalftoneAppBar(title: '点赞 · 收藏', showBack: false),
            body: ValueListenableBuilder<int>(
              valueListenable: liked,
              builder: (context, n, _) => ListView(children: [
                _cell(
                    'Like · 420 / 330 / 240 / 150 ms',
                    Row(children: [
                      for (var i = 0; i < 4; i++)
                        LikeButton(isLiked: i < n, label: '${12 + (i < n ? 1 : 0)}', color: null, onPressed: () {}),
                    ])),
                _cell(
                    'Save',
                    ValueListenableBuilder<bool>(
                      valueListenable: saved,
                      builder: (context, s, _) =>
                          HTick(active: s, child: HalftoneIcon(s ? Icons.bookmark : Icons.bookmark_border, size: 22)),
                    )),
              ]),
            ),
          ));
      await tester.pump();
      // Each heart is liked 90ms after the one before, so the frame shows the burst at four moments
      for (var i = 4; i > 0; i--) {
        liked.value = 5 - i;
        await tester.pump(const Duration(milliseconds: 90));
      }
      saved.value = true;
      await tester.pump(const Duration(milliseconds: 60));
      await saveShot(tester, '42_like_burst');
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('Should not burst with animations off', (tester) async {
      final liked = ValueNotifier(false);
      await pumpShotApp(
          tester,
          Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: liked,
              builder: (context, l, _) => LikeButton(isLiked: l, label: '1', color: null, onPressed: () {}),
            ),
          ),
          aboveApp: _stillApp);
      liked.value = true;
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse, reason: 'Liking with animations off just switches the glyph');
    });

    testWidgets('43 dialog rises in .22s and stays still with animations off', (tester) async {
      await pumpShotApp(
          tester,
          Builder(
            builder: (context) => Scaffold(
              appBar: const HalftoneAppBar(title: '设置', showBack: false),
              body: Center(
                child: FilledButton(
                  onPressed: () => showHalftoneDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('删除文件夹？'),
                      content: const Text('文件夹里的推文会回到“未归档”。'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
                        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('删除')),
                      ],
                    ),
                  ),
                  child: const Text('打开'),
                ),
              ),
            ),
          ),
          brightness: Brightness.dark);
      await tester.tap(find.text('打开'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final mid = tester.getTopLeft(find.byType(AlertDialog)).dy;
      await tester.pump(HalftoneDurations.dialogIn);
      final end = tester.getTopLeft(find.byType(AlertDialog)).dy;
      expect(mid, greaterThan(end), reason: 'The dialog should rise into place');
      expect(ModalRoute.of(tester.element(find.byType(AlertDialog)))!.animation!.status, AnimationStatus.completed,
          reason: 'and be done within .22s');
      await saveShot(tester, '43_dialog');
    });

    testWidgets('Should open dialogs and sheets at once with animations off', (tester) async {
      late BuildContext ctx;
      await pumpShotApp(tester, Builder(builder: (context) {
        ctx = context;
        return const Scaffold(body: SizedBox.expand());
      }), aboveApp: _stillApp);
      expect(HalftoneMotionStyles.sheet(ctx), AnimationStyle.noAnimation);
      expect(HalftoneMotionStyles.menu(ctx), AnimationStyle.noAnimation);
      unawaited(showHalftoneDialog<void>(context: ctx, builder: (_) => const AlertDialog(title: Text('确定？'))));
      await tester.pump();
      expect(find.text('确定？'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse, reason: 'The dialog should be there in the first frame');
    });

    testWidgets('Should land the selected tab icon', (tester) async {
      await pumpShotApp(tester, const Scaffold(body: Center(child: HalftoneNavIcon(Icon(Icons.home)))));
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.hasRunningAnimations, isTrue);
      await _run(tester, const Duration(milliseconds: 500));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('Should not land the tab icon with animations off', (tester) async {
      await pumpShotApp(tester, const Scaffold(body: Center(child: HalftoneNavIcon(Icon(Icons.search)))),
          aboveApp: _stillApp);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('Mute', () {
    testWidgets('44 profile: the owner stays, muted words and other accounts fold', (tester) async {
      ignoreImageErrors();
      final chains = _chains('vars-2a4d9c').take(6).toList();
      final owner = chains[0].tweets.first.user!.screenName!;
      final other = chains.skip(1).map((c) => c.tweets.first.user!.screenName!).firstWhere((h) => h != owner);
      await pumpShotApp(
        tester,
        Scaffold(
          appBar: HalftoneAppBar(title: '@$owner', showBack: false),
          body: ListView(children: [
            for (final c in chains)
              MuteGate(
                key: ValueKey(c.id),
                chain: c,
                owner: owner,
                child: TweetConversation(id: c.id, tweets: c.tweets, username: owner, isPinned: false),
              ),
          ]),
        ),
        prefs: {optionMutedAccounts: '$owner\n$other', optionMutedWords: ''},
      );
      await settleShot(tester);
      final folded = chains.where((c) => MuteFilter(accounts: [other]).matchChain(c) != null).length;
      expect(folded, greaterThan(0));
      expect(find.byType(MutedChainRow), findsNWidgets(folded),
          reason: "Only the other muted account folds: the owner's own posts stay on their profile");
      await saveShot(tester, '44_profile_mute');

      await tester.tap(find.byType(MutedChainRow).first);
      await settleShot(tester, frames: 4);
      expect(find.byType(MutedChainRow), findsNWidgets(folded - 1), reason: '"Show" unfolds one post');
    });

    testWidgets('45 muting from the more menu folds the rest of the feed', (tester) async {
      ignoreImageErrors();
      final chains = _chains('vars-2a4d9c').take(6).toList();
      final handle = chains[0].tweets.first.user!.screenName!;
      await pumpShotApp(
        tester,
        Scaffold(
          appBar: const HalftoneAppBar(title: '回复', showBack: false),
          body: ListView(children: [
            for (final c in chains)
              MuteGate(
                  key: ValueKey(c.id),
                  chain: c,
                  child: TweetConversation(id: c.id, tweets: c.tweets, username: null, isPinned: false)),
          ]),
        ),
        prefs: {optionTweetActions: defaultTweetActions.withToggled(TweetAction.more).encode(), optionMutedAccounts: ''},
      );
      await settleShot(tester);
      expect(find.byType(MutedChainRow), findsNothing);
      await tester.ensureVisible(find.byIcon(Icons.more_vert).first);
      await settleShot(tester, frames: 2);
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await settleShot(tester, frames: 8);
      expect(find.text('静音 @$handle'), findsOneWidget, reason: 'The more menu offers to mute the author');
      await saveShot(tester, '45_more_mute_author');

      await tester.tap(find.text('静音 @$handle'));
      await settleShot(tester, frames: 8);
      expect(find.byType(MutedChainRow), findsWidgets, reason: 'The author is folded right away');
      expect(find.text('已静音 @$handle'), findsOneWidget, reason: 'A toast confirms, with undo');
      await saveShot(tester, '46_muted_toast');
    });
  });

  testWidgets('47 reduced motion: every drawing at rest', (tester) async {
    await pumpShotApp(
        tester,
        Scaffold(
          appBar: const HalftoneAppBar(title: '减少动画', showBack: false),
          body: ListView(children: const [
            _Cell('Refresh', HalftoneRefreshTag(phase: HalftoneRefreshPhase.refreshing, progress: 1)),
            _Cell('Empty', HalftoneEmptyArt(width: 140)),
            _Cell('Offline', HalftoneOfflineArt(width: 140)),
            _Cell('Mark', HalftoneMark(size: 48)),
          ]),
        ),
        aboveApp: _stillApp);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    await saveShot(tester, '47_reduced_motion');
  });
}

void _noop() {}

/// Lets [time] pass frame by frame (a single long pump draws one frame, so a looping drawing would only advance
/// one loop).
Future<void> _run(WidgetTester tester, Duration time) async {
  final steps = time.inMilliseconds ~/ 50 + 1;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

class _Cell extends StatelessWidget {
  final String label;
  final Widget child;

  const _Cell(this.label, this.child);

  @override
  Widget build(BuildContext context) =>
      _cell(label, Align(alignment: Alignment.centerLeft, child: child));
}
