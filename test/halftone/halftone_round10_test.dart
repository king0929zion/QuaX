// Round 10: more animated drawings (search magnifier, end of feed, follow check, bookmark drops, live Space wave,
// dot loaders and rings) and the experience fixes (opaque pull-to-refresh plate, dark hairline contrast, readable
// width on tablets). Checks each drawing runs, ends by itself (loaders excepted, they run while loading) and stands
// still when animations are off. With HALFTONE_SHOTS set, frames are drawn to PNG (48–56).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quax/client/client.dart';
import 'package:quax/group/feed_refresh_controller.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/motion_art.dart';
import 'package:quax/halftone/refresh.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/main.dart' show setTimeagoLocales;
import 'package:quax/space/space_status.dart';
import 'package:quax/tweet/conversation.dart';
import 'package:quax/tweet/paginated_tweet_list.dart';

import '../fixtures.dart';
import '../space/recorded_spaces.dart';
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

Widget _stillApp(Widget app) => HalftoneMotion(disabled: true, child: app);

Widget _feed(TweetFeedController feed, List<TweetChain> chains, {String title = '关注'}) =>
    Provider<FeedRefreshController>.value(
      value: FeedRefreshController(),
      child: Scaffold(
        appBar: HalftoneAppBar(title: title, showBack: false),
        body: PaginatedTweetList(
          feed: feed,
          loadPage: (cursor) async => (chains: chains, nextCursor: null),
          username: null,
          onRefresh: () async {},
          firstPageErrorPrefix: (l10n) => 'Unable to load',
          newPageErrorPrefix: (l10n) => 'Unable to load more',
          emptyMessage: '这里还没有推文',
        ),
      ),
    );

/// Lets [time] pass frame by frame, so looping drawings really loop.
Future<void> _run(WidgetTester tester, Duration time) async {
  final steps = time.inMilliseconds ~/ 50 + 1;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + .05) / (lo + .05);
}

class _Cell extends StatelessWidget {
  final String label;
  final Widget child;

  const _Cell(this.label, this.child);

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(), style: HalftoneType.label(h.mute, size: 10.5)),
        const SizedBox(height: 10),
        child,
      ]),
    );
  }
}

/// A toggle that turns [build]'s `active` on when [on] says so, to start the follow and save animations.
class _Toggle extends StatelessWidget {
  final ValueNotifier<bool> on;
  final Widget Function(bool active) builder;

  const _Toggle(this.on, this.builder);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(valueListenable: on, builder: (_, v, _) => builder(v));
}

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

  testWidgets('48 search with no results: the magnifier sweeps, then rests', (tester) async {
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '搜索', showBack: false),
        body: Center(child: HalftoneEmpty.search(title: '没有结果', message: '换个关键词试试')),
      ),
    );
    await tester.pump();
    await _run(tester, const Duration(milliseconds: 700));
    expect(find.byType(HalftoneSearchArt), findsOneWidget, reason: 'No results shows the magnifier, not the empty frame');
    expect(find.byType(HalftoneEmptyArt), findsNothing);
    final doodle = tester.state<HalftoneDoodleState>(find.byType(HalftoneDoodle));
    expect(doodle.isMoving, isTrue, reason: 'The magnifier is sweeping');
    expect(tester.takeException(), isNull);
    await saveShot(tester, '48_search_no_results');
    await _run(tester, const Duration(milliseconds: 4400));
    expect(doodle.isMoving, isFalse, reason: 'Two passes, then it rests');
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('49 the end of the feed is drawn once', (tester) async {
    ignoreImageErrors();
    final feed = TweetFeedController();
    addTearDown(feed.dispose);
    await pumpShotApp(tester, _feed(feed, _chains('vars-2a4d9c').take(3).toList()));
    await settleShot(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
    await tester.pump();
    await _run(tester, const Duration(milliseconds: 1150));
    expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'Pictures load behind the dot scan');
    final semantics = tester.ensureSemantics();
    final end = find.byKey(const ValueKey('halftone-list-end'));
    expect(end, findsOneWidget, reason: 'A feed with no next page ends with the drawing');
    expect(find.text('没有更多了'.toUpperCase()), findsOneWidget);
    expect(find.bySemanticsLabel('没有更多了'), findsOneWidget, reason: 'Read out as one phrase');
    semantics.dispose();
    await saveShot(tester, '49_feed_end');
    await _run(tester, const Duration(milliseconds: 200));
    expect(tester.state<HalftoneDoodleState>(find.descendant(of: end, matching: find.byType(HalftoneDoodle))).isMoving,
        isFalse,
        reason: 'Plays once');
  });

  testWidgets('50 follow check and bookmark drops', (tester) async {
    final followed = ValueNotifier(false);
    final saved = ValueNotifier(false);
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '关注与收藏', showBack: false),
        body: ListView(children: [
          _Cell(
              '关注 · 画勾',
              _Toggle(
                  followed,
                  (v) => HDrawCheck(
                      active: v, child: HalftoneIcon(v ? Icons.person_remove : Icons.person_add, size: 28)))),
          _Cell(
              '收藏 · 落网点',
              _Toggle(
                  saved,
                  (v) => HTick(
                      active: v, drops: true, child: HalftoneIcon(v ? Icons.bookmark : Icons.bookmark_border, size: 28)))),
        ]),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('htick-drops')), findsNothing);
    followed.value = true;
    saved.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final check = tester.state<HDrawCheckState>(find.byType(HDrawCheck));
    expect(check.isMoving, isTrue, reason: 'Following draws the check');
    expect(find.byKey(const ValueKey('htick-drops')), findsOneWidget, reason: 'Saving drops dots from the notch');
    await saveShot(tester, '50_follow_save');
    await _run(tester, const Duration(milliseconds: 900));
    expect(check.isMoving, isFalse);
    expect(find.byKey(const ValueKey('htick-drops')), findsNothing, reason: 'The drops are gone once it lands');
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('51 a live Space talks in dots', (tester) async {
    final live = spaceOf(recordedSpace(isLive));
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: 'Spaces', showBack: false),
        body: ListView(children: [
          _Cell('直播状态', SpaceStatusLine(space: live)),
          const _Cell('声波 · 放大', HalftoneSpaceWave(height: 44)),
        ]),
      ),
    );
    await tester.pump();
    await _run(tester, const Duration(milliseconds: 500));
    final wave = find.byKey(const ValueKey('halftone-space-wave'));
    expect(wave, findsNWidgets(2), reason: 'A live status carries the wave');
    expect(tester.state<HalftoneDoodleState>(wave.first).isMoving, isTrue);
    await saveShot(tester, '51_space_live_wave');
    await _run(tester, const Duration(milliseconds: 4400));
    expect(tester.state<HalftoneDoodleState>(wave.first).isMoving, isFalse, reason: 'Three loops, then still');
  });

  testWidgets('52 dot loaders replace the round spinners', (tester) async {
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '加载', showBack: false),
        body: ListView(children: [
          _Cell(
              '视频缓冲',
              Container(
                  width: 220,
                  height: 124,
                  color: Colors.black,
                  alignment: Alignment.center,
                  child: const HalftoneDotLoader(color: Colors.white))),
          const _Cell('Space 卡片', HalftoneDotLoader()),
          const _Cell('录音下载 40%', HalftoneDotRing(value: .4, semanticsLabel: '下载中', semanticsValue: '40%')),
          _Cell(
              '播放键等待',
              Builder(
                  builder: (context) => Container(
                      width: 56,
                      height: 56,
                      color: Halftone.of(context).ink,
                      alignment: Alignment.center,
                      child: HalftoneDotRing(
                          size: 36,
                          color: Halftone.of(context).bg,
                          trackColor: Halftone.of(context).bg.withValues(alpha: .35))))),
          const _Cell('翻译中', HalftoneDotRing(size: 18)),
        ]),
      ),
    );
    final semantics = tester.ensureSemantics();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.hasRunningAnimations, isTrue, reason: 'Loaders run while loading');
    expect(find.bySemanticsLabel('加载中'), findsWidgets, reason: 'Loaders are read out as loading');
    final ring = tester.state<HalftoneDotRingState>(find.byType(HalftoneDotRing).first);
    expect(ring.isMoving, isFalse, reason: 'A ring with a value needs no ticker');
    semantics.dispose();
    await saveShot(tester, '52_dot_loaders');
  });

  testWidgets('53 pulling halfway shows an opaque plate', (tester) async {
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '关注', showBack: false),
        body: HalftoneRefresh(
          onRefresh: () async {},
          child: ListView(children: [
            for (var i = 0; i < 30; i++)
              Container(
                height: 64,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('第 $i 行：这一行的文字不应透过下拉提示显示出来', maxLines: 1),
              ),
          ]),
        ),
      ),
    );
    await tester.pump();
    final gesture = await tester.startGesture(tester.getCenter(find.byType(ListView)));
    for (var i = 0; i < 2; i++) {
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump(const Duration(milliseconds: 16));
    }
    final tag = find.byKey(const ValueKey('halftone-refresh-tag'));
    expect(tag, findsOneWidget);
    final plateOpacity = tester.widget<Opacity>(find.ancestor(of: tag, matching: find.byType(Opacity)).first);
    expect(plateOpacity.opacity, 1.0, reason: 'The plate is opaque from the first pixel of the pull');
    final content = tester.widget<Opacity>(find.descendant(of: tag, matching: find.byType(Opacity)).first);
    expect(content.opacity, lessThan(1.0), reason: 'Only its dots and words fade in');
    await saveShot(tester, '53_refresh_opaque_plate');
    await gesture.up();
    await _run(tester, const Duration(milliseconds: 800));
  });

  testWidgets('54 dark hairlines reach 3:1 and stay 1px', (tester) async {
    ignoreImageErrors();
    expect(_contrast(HalftoneColors.dark.line, HalftoneColors.dark.bg), greaterThanOrEqualTo(3.0));
    expect(_contrast(HalftoneColors.trueBlack.line, HalftoneColors.trueBlack.bg), greaterThanOrEqualTo(3.0));
    expect(_contrast(HalftoneColors.dark.line, HalftoneColors.dark.bg), lessThan(3.6), reason: 'Not heavier than needed');
    final feed = TweetFeedController();
    addTearDown(feed.dispose);
    await pumpShotApp(tester, _feed(feed, _chains('vars-2a4d9c').take(6).toList()), brightness: Brightness.dark);
    await settleShot(tester);
    expect(tester.takeException(), isNull);
    await saveShot(tester, '54_feed_dark_hairlines');
  });

  testWidgets('55 a tablet in landscape keeps posts at a readable width, centered', (tester) async {
    ignoreImageErrors();
    final feed = TweetFeedController();
    addTearDown(feed.dispose);
    await pumpShotApp(tester, _feed(feed, _chains('vars-2a4d9c').take(6).toList()));
    tester.view
      ..physicalSize = const Size(3840, 2400)
      ..devicePixelRatio = 3;
    await settleShot(tester);
    final post = find.byType(TweetConversation).first;
    final rect = tester.getRect(post);
    expect(rect.width, lessThanOrEqualTo(kHalftoneReadableWidth));
    expect((rect.center.dx - 640).abs(), lessThan(1), reason: 'Centered on a 1280dp wide screen');
    expect(tester.takeException(), isNull);
    await saveShot(tester, '55_tablet_feed');
  });

  testWidgets('56 reduced motion: the round 10 drawings at rest', (tester) async {
    final live = spaceOf(recordedSpace(isLive));
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '减少动画', showBack: false),
        body: ListView(children: [
          const _Cell('Search', HalftoneSearchArt(width: 140)),
          const _Cell('Feed end', HalftoneListEnd()),
          _Cell('Space', SpaceStatusLine(space: live)),
          const _Cell('Loader', HalftoneDotLoader()),
          const _Cell('Ring', HalftoneDotRing()),
        ]),
      ),
      aboveApp: _stillApp,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isFalse, reason: 'Nothing moves, loaders included');
    await saveShot(tester, '56_reduced_motion_r10');
  });
}
