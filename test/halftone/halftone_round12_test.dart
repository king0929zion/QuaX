// Round 12: the polish pass. One set of motion tokens, the feel of print (fixed misregistration and spread, a paper
// grain drawn once and cached), press feedback, loaders and photos that never flash, everything still with animations
// off — and the merge of upstream v4.24.1, whose cookies move to the secure storage when Halftone 4.23.1+halftone.4 is
// updated. With HALFTONE_SHOTS set, frames are drawn to PNG (68–76).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quax/client/accounts.dart';
import 'package:quax/client/client.dart';
import 'package:quax/constants.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/database/repository.dart';
import 'package:quax/group/feed_limit.dart';
import 'package:quax/group/feed_refresh_controller.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/motion_art.dart';
import 'package:quax/halftone/motion_art_r11.dart';
import 'package:quax/halftone/states.dart';
import 'package:quax/halftone/texture.dart';
import 'package:quax/halftone/theme.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/main.dart' show setTimeagoLocales;
import 'package:quax/settings/_backup_password_dialogs.dart';
import 'package:quax/settings/_theme.dart';
import 'package:quax/tweet/paginated_tweet_list.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../client/fresh_accounts.dart';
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

Widget _feed(TweetFeedController feed, List<TweetChain> chains, {Widget? header}) => Provider<FeedRefreshController>.value(
      value: FeedRefreshController(),
      child: Scaffold(
        appBar: const HalftoneAppBar(title: '关注', showBack: false),
        body: PaginatedTweetList(
          feed: feed,
          header: header,
          loadPage: (cursor) async => (chains: chains, nextCursor: null),
          username: null,
          onRefresh: () async {},
          firstPageErrorPrefix: (l10n) => 'Unable to load',
          newPageErrorPrefix: (l10n) => 'Unable to load more',
          emptyMessage: '这里还没有推文',
        ),
      ),
    );

Widget _pushed(Widget screen) => Navigator(
      onGenerateInitialRoutes: (_, _) => [
        MaterialPageRoute(builder: (_) => const Scaffold()),
        MaterialPageRoute(builder: (_) => screen),
      ],
    );

Future<void> _run(WidgetTester tester, Duration time) async {
  final steps = time.inMilliseconds ~/ 50 + 1;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The largest value [curve] reaches between 0 and 1.
double _peak(Curve curve) {
  var top = 0.0;
  for (var i = 0; i <= 400; i++) {
    final v = curve.transform(i / 400);
    if (v > top) top = v;
  }
  return top;
}

/// Records the dots and rectangles a painter lays down.
class _RecordingCanvas implements Canvas {
  final circles = <(Offset, double, Color)>[];
  final rects = <(Rect, Color)>[];

  @override
  void drawCircle(Offset c, double radius, Paint paint) => circles.add((c, radius, paint.color));

  @override
  void drawRect(Rect rect, Paint paint) => rects.add((rect, paint.color));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Rows extends StatelessWidget {
  final VoidCallback? onTap;

  const _Rows({this.onTap});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const HalftoneAppBar(title: '设置', showBack: false),
        body: ListView(children: [
          for (final (i, (icon, title, sub)) in [
            (Icons.palette, '主题', '浅色 · 强调色'),
            (Icons.text_fields, '正文', '字号与行距'),
            (Icons.notifications, '通知', '仅在本机'),
            (Icons.lock_outline, '账号', '已加密保存在本机'),
            (Icons.download, '下载', '保存位置'),
            (Icons.info_outline, '关于', 'QuaX Halftone'),
          ].indexed)
            HalftoneRow(
              key: ValueKey('row-$i'),
              index: i,
              leading: HalftoneIcon(icon),
              title: title,
              subtitle: sub,
              onTap: onTap ?? () {},
            ),
        ]),
      );
}

void main() {
  setUpAll(() async {
    HttpOverrides.global = ShotImageHttpOverrides();
    await loadShotFonts();
    setTimeagoLocales();
    sqfliteFfiInit();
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

  group('Motion tokens', () {
    test('Should give every duration a place on one ascending scale', () {
      final ms = HMotion.durations.map((d) => d.inMilliseconds).toList();
      expect(ms, orderedEquals([...ms]..sort()), reason: 'short < medium < long < extra long < loop < ambient');
      expect(ms.toSet().length, ms.length, reason: 'Two tokens with the same time would be one token');
      expect(HMotion.short.inMilliseconds, lessThanOrEqualTo(200), reason: 'Press feedback has to feel immediate');
      expect(HMotion.long.inMilliseconds, lessThanOrEqualTo(600), reason: 'A drawing tied to a tap must not lag it');
    });

    test('Should make every named duration one of the tokens', () {
      final named = {
        'fadeIn': HalftoneDurations.fadeIn,
        'rise': HalftoneDurations.rise,
        'shim': HalftoneDurations.shim,
        'pop': HalftoneDurations.pop,
        'burst': HalftoneDurations.burst,
        'roll': HalftoneDurations.roll,
        'page': HalftoneDurations.page,
        'under': HalftoneDurations.under,
        'tabUnderline': HalftoneDurations.tabUnderline,
        'navIndicator': HalftoneDurations.navIndicator,
        'sheet': HalftoneDurations.sheet,
        'scrim': HalftoneDurations.scrim,
        'toast': HalftoneDurations.toast,
        'color': HalftoneDurations.color,
        'press': HalftoneDurations.press,
        'fab': HalftoneDurations.fab,
        'quick': HalftoneDurations.quick,
        'snap': HalftoneDurations.snap,
        'expand': HalftoneDurations.expand,
        'dialogIn': HalftoneDurations.dialogIn,
        'dialogOut': HalftoneDurations.dialogOut,
        'sheetOut': HalftoneDurations.sheetOut,
        'refreshSettle': HalftoneDurations.refreshSettle,
        'doodleLoop': HalftoneDurations.doodleLoop,
      };
      for (final MapEntry(:key, :value) in named.entries) {
        expect(HMotion.durations, contains(value), reason: '$key should be a motion token');
      }
      expect(HalftoneDurations.dialogOut, lessThan(HalftoneDurations.dialogIn), reason: 'Things leave faster than they come');
      expect(HalftoneDurations.sheetOut, lessThan(HalftoneDurations.sheet));
    });

    test('Should keep the springs restrained', () {
      expect(_peak(HMotion.settle), lessThan(1.04), reason: 'An indicator should barely pass its place');
      expect(_peak(HMotion.pop), lessThan(1.08), reason: 'A landing mark may pop, a little');
      expect(_peak(HMotion.standard), closeTo(1, .001), reason: 'Standard motion never overshoots');
      expect(_peak(HMotion.emphasized), closeTo(1, .001));
      expect(kHalftoneSpring, same(HMotion.settle));
      expect(kHalftoneOvershoot, same(HMotion.pop));
      expect(kHalftoneEase, same(HMotion.emphasized));
    });

    test('Should leave no time or curve of their own in the drawings', () {
      const files = [
        'lib/halftone/doodles.dart',
        'lib/halftone/motion.dart',
        'lib/halftone/motion_art.dart',
        'lib/halftone/motion_art_r11.dart',
        'lib/halftone/motion_kit.dart',
        'lib/halftone/refresh.dart',
        'lib/halftone/states.dart',
        'lib/halftone/texture.dart',
      ];
      for (final path in files) {
        final source = File(path).readAsStringSync();
        expect(RegExp(r'Duration\(milliseconds').hasMatch(source), isFalse,
            reason: '$path should take its durations from HMotion');
        expect(RegExp(r'Curves\.').hasMatch(source), isFalse, reason: '$path should take its curves from HMotion');
      }
    });
  });

  group('Ink', () {
    test('Should place each dot a fixed, small way off its place', () {
      for (final p in [const Offset(4, 9), const Offset(60, 40), const Offset(118, 2)]) {
        expect(inkWobble(p), inkWobble(p), reason: 'The same place gives the same wobble on every frame: no flicker');
        expect(inkWobble(p).distance, lessThanOrEqualTo(HInk.wobble * 1.42));
        expect((inkSpread(p) - 1).abs(), lessThanOrEqualTo(HInk.spread + 1e-9));
        final near = inkWobble(p + const Offset(.05, .05));
        expect((near - inkWobble(p)).distance, lessThan(.05),
            reason: 'A dot that moves a little shifts a little, so a moving dot glides instead of jumping');
      }
    });

    test('Should print the red plate off the black one, always by the same offset', () {
      final canvas = _RecordingCanvas();
      const at = Offset(30, 30);
      inkDot(canvas, at, 2, Paint()..color = HalftoneColors.light.ink);
      inkDot(canvas, at, 2, Paint()..color = HalftoneColors.light.accent);
      inkDot(canvas, at, 2, Paint()..color = HalftoneColors.dark.accent.withValues(alpha: .5));
      void near(Offset a, Offset b, {String? reason}) {
        expect(a.dx, closeTo(b.dx, 1e-9), reason: reason);
        expect(a.dy, closeTo(b.dy, 1e-9), reason: reason);
      }

      near(canvas.circles[1].$1 - canvas.circles[0].$1, HInk.registration);
      near(canvas.circles[2].$1 - canvas.circles[0].$1, HInk.registration, reason: 'A fading red dot stays on the red plate');
      inkRect(canvas, const Rect.fromLTWH(0, 0, 4, 4), Paint()..color = HalftoneColors.light.ink);
      inkRect(canvas, const Rect.fromLTWH(0, 0, 4, 4), Paint()..color = HalftoneColors.light.accent);
      expect(canvas.rects[0].$1.topLeft, Offset.zero, reason: 'Black ink and the planes stay exactly in place');
      near(canvas.rects[1].$1.topLeft, HInk.registration);
    });
  });

  group('Paper grain', () {
    setUp(HalftonePaperCache.clear);

    testWidgets('Should draw the grain once and never again while scrolling or rebuilding', (tester) async {
      await pumpShotApp(tester, const HalftonePaper(child: _Rows()));
      await _run(tester, const Duration(milliseconds: 800));
      expect(HalftonePaperCache.generations, 1, reason: 'One tile for this tone and pixel ratio');
      final paints = HalftonePaperPainter.debugPaints;

      await tester.fling(find.byType(ListView), const Offset(0, -400), 1500);
      await _run(tester, const Duration(milliseconds: 900));
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await _run(tester, const Duration(milliseconds: 600));

      expect(HalftonePaperCache.generations, 1, reason: 'Scrolling must never draw the grain again');
      expect(HalftonePaperPainter.debugPaints, paints,
          reason: 'The grain is its own layer: scrolling the list under it must not repaint it');
      expect(find.byKey(const ValueKey('halftone-paper')), findsOneWidget);
    });

    testWidgets('Should keep one tile per tone, shared by every screen', (tester) async {
      for (final (brightness, trueBlack) in [(Brightness.light, false), (Brightness.dark, false), (Brightness.dark, true)]) {
        await pumpShotApp(tester,
            Theme(data: buildHalftoneTheme(brightness, trueBlack: trueBlack), child: const HalftonePaper(child: _Rows())));
        await _run(tester, const Duration(milliseconds: 600));
      }
      expect(HalftonePaperCache.generations, 3, reason: 'Light, dark and pure black each get their own grain');
      await pumpShotApp(tester, const HalftonePaper(child: _Rows()));
      await _run(tester, const Duration(milliseconds: 600));
      expect(HalftonePaperCache.generations, 3, reason: 'Coming back to light reuses its tile');
      expect(halftonePaperToneOf(HalftoneColors.trueBlack), HalftonePaperTone.black);
      expect(halftonePaperToneOf(HalftoneColors.dark), HalftonePaperTone.dark);
      expect(halftonePaperToneOf(HalftoneColors.light), HalftonePaperTone.light);
    });

    testWidgets('Should lay nothing over the app when turned off, and hide the grain from screen readers', (tester) async {
      await pumpShotApp(tester, const HalftonePaper(enabled: false, child: _Rows()));
      expect(find.byKey(const ValueKey('halftone-paper')), findsNothing);
      await _run(tester, const Duration(milliseconds: 600));
      await pumpShotApp(tester, const HalftonePaper(child: _Rows()));
      await _run(tester, const Duration(milliseconds: 600));
      expect(find.descendant(of: find.byType(ExcludeSemantics), matching: find.byKey(const ValueKey('halftone-paper'))),
          findsOneWidget);
      expect(find.descendant(of: find.byType(IgnorePointer), matching: find.byKey(const ValueKey('halftone-paper'))),
          findsOneWidget, reason: 'The grain must never take a tap');
    });
  });

  group('Press feedback', () {
    HalftonePressState press(WidgetTester tester, int row) => tester.state<HalftonePressState>(
        find.descendant(of: find.byKey(ValueKey('row-$row')), matching: find.byType(HalftonePress)));

    testWidgets('Should sink while pressed, spring back, and still deliver the tap', (tester) async {
      var taps = 0;
      await pumpShotApp(tester, _Rows(onTap: () => taps++));
      await _run(tester, const Duration(milliseconds: 900));

      final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('row-1'))));
      await _run(tester, HMotion.short);
      expect(press(tester, 1).depth, closeTo(1, .01), reason: 'Fully sunk within the short token');
      expect(press(tester, 0).depth, 0, reason: 'Only the pressed row sinks');
      final pressedSize = tester.getSize(find.byKey(const ValueKey('row-1')));
      expect(pressedSize.width, greaterThan(0));

      await gesture.up();
      await _run(tester, HMotion.medium + HMotion.stagger);
      expect(press(tester, 1).depth, 0, reason: 'Back at rest after the medium token');
      expect(press(tester, 1).isMoving, isFalse);
      expect(taps, 1, reason: 'The feedback listens; it must never take the tap from the row');
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('Should let the ink go when the press turns into a scroll', (tester) async {
      await pumpShotApp(tester, const _Rows());
      await _run(tester, const Duration(milliseconds: 900));
      final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('row-2'))));
      await tester.pump(const Duration(milliseconds: 60));
      await gesture.moveBy(const Offset(0, -120));
      await gesture.cancel();
      await _run(tester, HMotion.medium + HMotion.stagger);
      expect(press(tester, 2).depth, 0, reason: 'A cancelled press must not leave a row sunk');
    });

    testWidgets('Should stay still with animations off', (tester) async {
      await pumpShotApp(tester, const HalftoneMotion(disabled: true, child: _Rows()));
      await tester.pump();
      final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('row-1'))));
      await tester.pump(const Duration(milliseconds: 100));
      expect(press(tester, 1).depth, 0, reason: 'With animations off the row does not sink');
      expect(press(tester, 1).isMoving, isFalse, reason: 'and starts no ticker (the ink well keeps its own highlight)');
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('Should give the avatars and pills the same sink', (tester) async {
      var taps = 0;
      await pumpShotApp(
          tester,
          Scaffold(
              body: Center(
                  child: HPressScale(
                      onTap: () => taps++, child: Container(width: 48, height: 48, color: const Color(0xFF111110))))));
      final gesture = await tester.startGesture(tester.getCenter(find.byType(HPressScale)));
      await _run(tester, HMotion.short);
      expect(tester.state<HalftonePressState>(find.byType(HalftonePress)).depth, closeTo(1, .01));
      await gesture.up();
      await _run(tester, HMotion.medium + HMotion.stagger);
      expect(taps, 1);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('No flash, no jump', () {
    double opacityOf(WidgetTester tester, Finder of) => tester
        .widgetList<FadeTransition>(find.descendant(of: of, matching: find.byType(FadeTransition)))
        .first
        .opacity
        .value;

    testWidgets('Should not flash a loader for a load that ends at once, and fade one in for a longer load',
        (tester) async {
      await pumpShotApp(tester, Scaffold(body: HalftoneLoading.page()));
      expect(opacityOf(tester, find.byType(HalftoneLoading)), 0, reason: 'The first frame shows no loader');
      await _run(tester, HMotion.short ~/ 2);
      expect(opacityOf(tester, find.byType(HalftoneLoading)), 0);
      await _run(tester, HMotion.short * 2);
      expect(opacityOf(tester, find.byType(HalftoneLoading)), 1, reason: 'A real wait shows the loader');
      expect(find.bySemanticsLabel('加载中'), findsOneWidget, reason: 'Screen readers hear it even while it fades in');
    });

    testWidgets('Should show the loader at once and still with animations off', (tester) async {
      await pumpShotApp(tester, HalftoneMotion(disabled: true, child: Scaffold(body: HalftoneLoading.page())));
      await tester.pump();
      expect(opacityOf(tester, find.byType(HalftoneLoading)), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('Should fade a photo up only when it was not already in memory', (tester) async {
      Widget photo(bool sync) => HalftoneImageFade(synchronous: sync, child: Container(width: 40, height: 40, color: const Color(0xFF111110)));
      await pumpShotApp(tester, Scaffold(body: Column(children: [KeyedSubtree(key: const ValueKey('a'), child: photo(false)), KeyedSubtree(key: const ValueKey('b'), child: photo(true))])));
      expect(opacityOf(tester, find.byKey(const ValueKey('a'))), 0, reason: 'A downloaded photo starts on the plate');
      expect(opacityOf(tester, find.byKey(const ValueKey('b'))), 1,
          reason: 'A photo already in memory (scrolling back) must not flash');
      await _run(tester, HMotion.medium + HMotion.stagger);
      expect(opacityOf(tester, find.byKey(const ValueKey('a'))), 1);
      expect(tester.hasRunningAnimations, isFalse);

      await pumpShotApp(tester, HalftoneMotion(disabled: true, child: Scaffold(body: photo(false))));
      await tester.pump();
      expect(opacityOf(tester, find.byType(HalftoneImageFade)), 1, reason: 'With animations off photos appear at once');
    });

    testWidgets('Should keep what was typed in a dialog while it is still opening', (tester) async {
      await pumpShotApp(tester, const Scaffold(body: Center(child: Text('open'))));
      showHalftoneDialog<void>(
          context: tester.element(find.text('open')),
          builder: (_) => const AlertDialog(content: TextField(key: ValueKey('typed'))));
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('typed')), 'correct horse');
      final state = tester.state(find.byKey(const ValueKey('typed')));
      await _run(tester, HalftoneDurations.dialogIn + HMotion.short);
      expect(tester.state(find.byKey(const ValueKey('typed'))), same(state),
          reason: 'The dialog must not be rebuilt from scratch when its opening motion ends');
      expect(find.text('correct horse'), findsOneWidget, reason: 'Text typed during the rise must stay');
    });

    testWidgets('Should rest every drawing on its last frame with animations off', (tester) async {
      await pumpShotApp(
          tester,
          const HalftoneMotion(
              disabled: true,
              child: Scaffold(
                  body: Column(children: [
                HalftoneEmptyArt(),
                HalftoneSearchArt(),
                HalftoneSavedEmptyArt(),
                HalftonePress(child: SizedBox(width: 40, height: 40)),
              ]))));
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.hasRunningAnimations, isFalse);
      for (final e in find.byType(HalftoneDoodle).evaluate()) {
        expect(((e as StatefulElement).state as HalftoneDoodleState).isMoving, isFalse);
      }
    });
  });

  group('Scrolling cost', () {
    testWidgets('Should keep no ticker running in a long list once it rests', (tester) async {
      ignoreImageErrors();
      final feed = TweetFeedController();
      addTearDown(feed.dispose);
      await pumpShotApp(tester, HalftonePaper(child: _feed(feed, _chains('vars-2a4d9c'))));
      await settleShot(tester);
      final paints = HalftonePaperPainter.debugPaints;
      for (var i = 0; i < 3; i++) {
        await tester.fling(find.byType(CustomScrollView).first, const Offset(0, -600), 2500);
        await _run(tester, const Duration(milliseconds: 1200));
      }
      await _run(tester, const Duration(milliseconds: 1500));
      for (final e in find.byType(HalftonePress).evaluate()) {
        expect(((e as StatefulElement).state as HalftonePressState).isMoving, isFalse,
            reason: 'A fling is not a press: no row may be left sinking or ticking');
      }
      expect(HalftonePaperPainter.debugPaints, paints, reason: 'Flinging a whole feed must not repaint the grain');
      expect(HalftonePaperCache.generations, 1);
    });
  });

  group('Updating from 4.23.1+halftone.4', () {
    useFreshAccounts();

    test('Should keep the user logged in, with the cookies moved out of the database', () async {
      final database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath,
          options: OpenDatabaseOptions(singleInstance: false));
      addTearDown(database.close);
      final plan = Repository.migrationPlan();
      // halftone.4 is upstream 4.23.1's database, version 33, with the accounts in clear in their table
      await plan(database, 0, 33);
      final main = Account(id: 'ct0-main', screenName: 'zion', authHeader: '{"Cookie":"auth_token=a;ct0=ct0-main"}');
      final second = Account(id: 'ct0-alt', screenName: null, authHeader: '{"Cookie":"auth_token=b;ct0=ct0-alt"}');
      await database.insert(tableAccounts, main.toMap());
      await database.insert(tableAccounts, second.toMap());

      await plan(database, 33, databaseVersion);

      forgetCachedAccounts(); // a new launch reads the secure storage again
      final accounts = await getAccounts();
      expect(accounts.map((a) => (a.id, a.screenName, a.authHeader)),
          unorderedEquals([(main.id, main.screenName, main.authHeader), (second.id, null, second.authHeader)]),
          reason: 'Every account of halftone.4 should still be there, with the session it had');
      final tables = await database.query('sqlite_master', where: 'name = ?', whereArgs: [tableAccounts]);
      expect(tables, isEmpty, reason: 'The cookies should no longer be readable in the database');

      await saveAccount(Account(id: 'ct0-new', screenName: 'ZION', authHeader: '{"Cookie":"auth_token=c"}'));
      expect((await getAccounts()).map((a) => a.id), unorderedEquals(['ct0-new', 'ct0-alt']),
          reason: 'Logging in again after the update replaces the migrated session of the same account');
    });
  });

  group('Screenshots', () {
    setUp(HalftonePaperCache.clear);

    for (final (n, name, brightness, trueBlack) in [
      (68, 'feed_paper_light', Brightness.light, false),
      (69, 'feed_paper_dark', Brightness.dark, false),
      (70, 'feed_paper_black', Brightness.dark, true),
    ]) {
      testWidgets('$n $name', (tester) async {
        ignoreImageErrors();
        final feed = TweetFeedController();
        addTearDown(feed.dispose);
        await pumpShotApp(
          tester,
          Theme(
            data: buildHalftoneTheme(brightness, trueBlack: trueBlack),
            child: HalftonePaper(
              child: _feed(feed, _chains('vars-2a4d9c').take(4).toList(),
                  header: const FeedLimitWarning(loadedSubscriptions: 50, totalSubscriptions: 132)),
            ),
          ),
          brightness: brightness,
        );
        await settleShot(tester);
        expect(find.byKey(const ValueKey('halftone-paper')), findsOneWidget);
        expect(find.byType(FeedLimitWarning), findsOneWidget, reason: 'The new upstream notice sits above the feed');
        await saveShot(tester, '${n}_$name');
      });
    }

    testWidgets('71 press_row_sink', (tester) async {
      await pumpShotApp(tester, const HalftonePaper(child: _Rows()));
      await _run(tester, const Duration(milliseconds: 900));
      final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('row-2'))) + const Offset(-90, 0));
      await _run(tester, HMotion.short);
      await saveShot(tester, '71_press_row_sink');
      await gesture.up();
      await _run(tester, HMotion.medium);
    });

    testWidgets('72 misregistration_closeup', (tester) async {
      await pumpShotApp(
        tester,
        HalftonePaper(
          child: Scaffold(
            appBar: const HalftoneAppBar(title: '网点 · 套印', showBack: false),
            body: ListView(padding: const EdgeInsets.all(16), children: const [
              Center(child: HalftoneSavedEmptyArt(width: 300)),
              SizedBox(height: 16),
              Center(child: HalftoneEmptyArt(width: 300, loops: 1)),
              SizedBox(height: 16),
              Center(child: HalftoneSearchArt(width: 260)),
            ]),
          ),
        ),
      );
      await _run(tester, const Duration(milliseconds: 5200));
      expect(tester.hasRunningAnimations, isFalse, reason: 'Every drawing rests on its last frame');
      await saveShot(tester, '72_misregistration_closeup');
    });

    testWidgets('73 backup_password_dialog', (tester) async {
      await pumpShotApp(tester, const HalftonePaper(child: Scaffold(body: Center(child: Text('导出')))));
      askNewBackupPassword(tester.element(find.text('导出')));
      await _run(tester, const Duration(milliseconds: 700));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(HalftoneIcon), findsWidgets, reason: 'The lock is a Halftone line glyph');
      await saveShot(tester, '73_backup_password_dialog');
    });

    testWidgets('74 restore_password_dark', (tester) async {
      await pumpShotApp(tester, const HalftonePaper(child: Scaffold(body: Center(child: Text('导入')))),
          brightness: Brightness.dark);
      askPasswordAndDecryptAccounts(tester.element(find.text('导入')), const {'version': 1});
      await _run(tester, const Duration(milliseconds: 700));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing, reason: 'Halftone shows its own loader, not Material\'s');
      await saveShot(tester, '74_restore_password_dark');
    });

    testWidgets('75 theme_settings_paper', (tester) async {
      ignoreImageErrors();
      await pumpShotApp(tester, _pushed(const SettingsThemeFragment()),
          prefs: {optionThemeMode: 'system', optionThemeColor: 'accent', optionThemePaperTexture: true});
      await settleShot(tester);
      await tester.scrollUntilVisible(find.text('纸张质感'), 200, scrollable: find.byType(Scrollable).last);
      await settleShot(tester, frames: 6);
      expect(find.text('纸张质感'), findsOneWidget, reason: 'The grain can be turned off in the theme settings');
      await saveShot(tester, '75_theme_settings_paper');
    });

    testWidgets('76 feed_limit_confirm', (tester) async {
      await pumpShotApp(
        tester,
        HalftonePaper(
          child: Scaffold(
            appBar: const HalftoneAppBar(title: '关注', showBack: false),
            body: ListView(children: const [FeedLimitWarning(loadedSubscriptions: 50, totalSubscriptions: 132)]),
          ),
        ),
      );
      await settleShot(tester, frames: 4);
      await tester.tap(find.byType(TextButton).first);
      await _run(tester, const Duration(milliseconds: 700));
      expect(find.byType(AlertDialog), findsOneWidget);
      await saveShot(tester, '76_feed_limit_confirm');
    });
  });
}
