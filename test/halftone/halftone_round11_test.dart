// Round 11: 23 more drawings tied to what the user does (switches, radios, theme, line spacing, bottom bar, text tabs,
// show more, refresh done, polls, translation, image viewer open / double tap / pages, six toasts, share, saved and
// subscriptions empty states, profile picture) and the action bar fix (the save icon was cut on narrow phones).
// Each drawing: mounts, plays on its trigger, rests by itself, stands still with animations off. With HALFTONE_SHOTS
// set, frames are drawn to PNG (57–67).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:quax/client/client.dart';
import 'package:quax/constants.dart';
import 'package:quax/group/feed_refresh_controller.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/motion_art_r11.dart';
import 'package:quax/halftone/refresh.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/halftone/theme.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/main.dart' show setTimeagoLocales;
import 'package:quax/subscriptions/_list.dart';
import 'package:quax/tweet/_expandable_tweet_text.dart';
import 'package:quax/tweet/action_row.dart';
import 'package:quax/tweet/paginated_tweet_list.dart';
import 'package:quax/ui/errors.dart';
import 'package:quax/ui/share_link_button.dart';
import 'package:quax/utils/clipboard.dart';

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

Finder _art(String id) => find.descendant(of: find.byKey(ValueKey('r11-$id')), matching: find.byType(HalftoneDoodle));

/// The drawing [id], or null when it is not on screen.
HalftoneDoodleState? _doodle(WidgetTester tester, String id) {
  final f = _art(id);
  return f.evaluate().isEmpty ? null : tester.state<HalftoneDoodleState>(f.first);
}

bool _anyMoving(WidgetTester tester) =>
    find.byType(HalftoneDoodle).evaluate().any((e) => (e as StatefulElement).state is HalftoneDoodleState &&
        ((e.state as HalftoneDoodleState).isMoving));

const _long = '这是一条很长的推文，用来测试“点击显示更多”。Halftone 的网点会在按钮原来的位置展开一行，然后淡去。'
    '每一行都足够长，可以换行好几次，直到超过八行的限制为止。';

class _Cell extends StatelessWidget {
  final String label;
  final Widget child;

  const _Cell(this.label, this.child);

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(), style: HalftoneType.label(h.mute, size: 10.5)),
        const SizedBox(height: 8),
        child,
      ]),
    );
  }
}

/// Rebuilds [builder] with a counter that a test bumps to trigger a drawing.
class _Harness extends StatefulWidget {
  final Widget Function(BuildContext context, int n) builder;

  const _Harness(this.builder, {super.key});

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int n = 0;

  void bump() => setState(() => n++);

  @override
  Widget build(BuildContext context) => widget.builder(context, n);
}

class _Case {
  final String id;
  final String name;
  final Widget Function(BuildContext context, int n) build;

  /// Plays when it appears rather than on a change.
  final bool onMount;
  final Duration run;

  /// How the user starts it, when it is not a rebuild with the next counter.
  final Future<void> Function(WidgetTester tester, GlobalKey<_HarnessState> key)? trigger;

  const _Case(this.id, this.name, this.build, {this.onMount = false, this.run = const Duration(milliseconds: 1600), this.trigger});
}

Widget _theme(int n) => Theme(
      data: buildHalftoneTheme(n.isOdd ? Brightness.dark : Brightness.light),
      child: const HalftoneThemeWipe(child: SizedBox(width: 300, height: 160)),
    );

final _cases = <_Case>[
  _Case('switch-spark', '设置开关拨动', (c, n) => HalftoneSwitch(value: n.isOdd, onChanged: (_) {})),
  _Case('radio-pulse', '单选选中脉冲', (c, n) => HalftoneRadioMark(selected: n.isOdd)),
  _Case('theme-wipe', '深浅色切换网点擦除', (c, n) => _theme(n)),
  _Case('line-spacing', '行距设置预览',
      (c, n) => const HalftoneLineSpacingPreview(prefKey: optionTweetsLineHeight),
      trigger: (tester, key) async {
        final prefs = PrefService.of(tester.element(find.byType(HalftoneLineSpacingPreview)), listen: false);
        prefs.set(optionTweetsLineHeight, 'relaxed');
      }),
  _Case('nav-trail', '底栏切换网点轨迹',
      (c, n) => SizedBox(width: 360, height: 6, child: HalftoneNavTrail(index: n % 3, count: 3))),
  _Case(
      'tab-landing',
      '文字页签落点',
      (c, n) => SizedBox(
          width: 360,
          child: HalftoneTextTabs<int>(
              options: const [(0, '全部'), (1, '喜欢'), (2, '文件夹')], value: n % 3, onChanged: (_) {}))),
  _Case('unfold', '展开长推文', (c, n) => const SizedBox(width: 320, child: ExpandableTweetText(textSpans: [TextSpan(text: '$_long$_long$_long$_long')])),
      trigger: (tester, key) => tester.tap(find.text('点击显示更多'))),
  _Case(
      'poll-bar',
      '投票条填充',
      (c, n) => SizedBox(
          width: 300,
          height: 40,
          child: HalftonePollBar(value: .62, fill: Halftone.of(c).accent, track: Halftone.of(c).soft)),
      onMount: true),
  _Case('translate-mark', '翻译完成',
      (c, n) => HTranslateMark(key: ValueKey(n), translated: true, play: n > 0, size: 24)),
  _Case('stage-open', '图片查看器打开',
      (c, n) => const SizedBox(width: 300, height: 200, child: HalftoneStageOpen(stage: Color(0xFF0F0F0E))),
      onMount: true),
  _Case('tap-pulse', '图片双击脉冲',
      (c, n) => n == 0 ? const SizedBox.square(dimension: 64) : HalftoneTapPulse(key: ValueKey(n))),
  _Case('page-dots', '多图翻页指示', (c, n) => HalftonePageDots(index: n % 3, count: 3)),
  for (final kind in HalftoneSnackKind.values)
    _Case('snack-${kind.name}', '提示 · ${kind.name}', (c, n) => HalftoneSnackArt(kind), onMount: true),
  _Case('share-arc', '分享按钮', (c, n) => HShareArcButton(icon: const HalftoneIcon(Icons.share), onPressed: () {}),
      trigger: (tester, key) => tester.tap(find.byType(HShareArcButton))),
  _Case('saved-empty', '收藏空状态', (c, n) => const HalftoneSavedEmptyArt(),
      onMount: true, run: const Duration(milliseconds: 3400)),
  _Case('frame-draw', '订阅空状态', (c, n) => const HalftoneFrameDraw(child: HalftoneIcon(Icons.people)), onMount: true),
  _Case('avatar-reveal', '资料页头像入场',
      (c, n) => const HalftoneAvatarReveal(size: 90, child: ColoredBox(color: Color(0xFFDD3322))),
      onMount: true),
];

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

  Future<GlobalKey<_HarnessState>> pumpCase(WidgetTester tester, _Case c, {bool still = false}) async {
    final key = GlobalKey<_HarnessState>();
    Widget body = Scaffold(body: Center(child: _Harness(c.build, key: key)));
    if (still) body = HalftoneMotion(disabled: true, child: body);
    await pumpShotApp(tester, body);
    await tester.pump();
    return key;
  }

  Future<void> fire(WidgetTester tester, _Case c, GlobalKey<_HarnessState> key) async {
    if (c.trigger != null) {
      await c.trigger!(tester, key);
    } else {
      key.currentState!.bump();
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  test('22 drawings checked one by one (plus the refresh plate, checked on its own: 23)', () {
    expect(_cases.length, 22);
    expect(_cases.map((c) => c.id).toSet().length, 22);
  });

  group('plays on its trigger, then rests', () {
    for (final c in _cases) {
      testWidgets('${c.id} (${c.name})', (tester) async {
        final key = await pumpCase(tester, c);
        if (!c.onMount) {
          expect(_doodle(tester, c.id)?.isMoving ?? false, isFalse, reason: 'Nothing moves before the trigger');
          await fire(tester, c, key);
        } else {
          await tester.pump(const Duration(milliseconds: 60));
        }
        final art = _doodle(tester, c.id);
        expect(art, isNotNull, reason: '${c.id} is mounted');
        expect(art!.isMoving, isTrue, reason: '${c.id} plays');
        expect(tester.takeException(), isNull);
        await _run(tester, c.run);
        expect(_doodle(tester, c.id)?.isMoving ?? false, isFalse, reason: '${c.id} rests on its last frame');
        expect(tester.hasRunningAnimations, isFalse, reason: 'No ticker left running');
      });
    }
  });

  group('stands still with animations off', () {
    for (final c in _cases) {
      testWidgets('${c.id} (${c.name})', (tester) async {
        final key = await pumpCase(tester, c, still: true);
        if (!c.onMount) await fire(tester, c, key);
        await tester.pump(const Duration(milliseconds: 60));
        expect(_anyMoving(tester), isFalse, reason: '${c.id} never starts');
        expect(tester.hasRunningAnimations, isFalse);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('the drawings are hidden from screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpShotApp(
        tester,
        Scaffold(
            body: ListView(children: const [
          HalftoneSavedEmptyArt(),
          HalftoneFrameDraw(child: SizedBox()),
          HalftoneSnackArt(HalftoneSnackKind.copied),
          HalftonePageDots(index: 0, count: 3),
        ])));
    await tester.pump();
    for (final id in ['saved-empty', 'frame-draw', 'snack-copied', 'page-dots']) {
      final node = tester.getSemantics(_art(id).first);
      expect(node.label, isEmpty, reason: '$id is decoration');
    }
    await _run(tester, const Duration(milliseconds: 3400));
    semantics.dispose();
  });

  testWidgets('the real places carry the new drawings', (tester) async {
    await pumpShotApp(
      tester,
      Scaffold(
        body: ListView(children: [
          HalftoneSwitch(value: true, onChanged: (_) {}),
          const HalftoneRadioMark(selected: true),
          const ShareLinkButton(path: '/i/lists/1'),
          EmptySubscriptions(
              icon: Icons.people, message: '还没有订阅', actionIcon: Icons.add, actionLabel: '导入', onAction: () {}),
          SizedBox(
            height: 64,
            child: HalftoneNavBar(selectedIndex: 0, count: 3, navigationBar: const SizedBox(height: 60)),
          ),
        ]),
      ),
    );
    await tester.pump();
    expect(find.byType(HSwitchSpark), findsOneWidget, reason: 'Settings switches spark');
    expect(find.byType(HRadioPulse), findsOneWidget, reason: 'Radios pulse');
    expect(find.byType(HShareArcButton), findsOneWidget, reason: 'Share buttons arc');
    expect(find.byType(HalftoneFrameDraw), findsOneWidget, reason: 'The empty subscriptions frame draws itself');
    expect(find.byType(HalftoneNavTrail), findsOneWidget, reason: 'The bottom bar leaves a trail');
    await _run(tester, const Duration(milliseconds: 1200));
  });

  testWidgets('toasts carry their drawing and keep their words', (tester) async {
    await pumpShotApp(tester, const Scaffold(body: SizedBox.expand()));
    final context = tester.element(find.byType(Scaffold));
    await tester.runAsync(() => copyToClipboard(context, 'https://x.com/i/status/1', '链接已复制'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('链接已复制'), findsOneWidget, reason: 'The words are still a plain text, read out by the toast');
    expect(_art('snack-copied'), findsOneWidget);
    await _run(tester, const Duration(milliseconds: 900));
    expect(_doodle(tester, 'snack-copied')!.isMoving, isFalse);
    showSnackBar(context, icon: '🙊', message: '保存失败');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('保存失败'), findsOneWidget);
    expect(_art('snack-error'), findsOneWidget, reason: 'Errors shake the red square instead of an emoji');
    expect(find.text('🙊'), findsNothing);
    showHalftoneToast(context, '已静音 @someone', action: '撤销', kind: HalftoneSnackKind.muted);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(_art('snack-muted'), findsOneWidget);
    await _run(tester, const Duration(milliseconds: 5000));
  });

  testWidgets('a finished pull to refresh says "Refreshed" with a drawn check, then leaves', (tester) async {
    final key = GlobalKey<HalftoneRefreshState>();
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '关注', showBack: false),
        body: HalftoneRefresh(
          key: key,
          onRefresh: () => Future<void>.delayed(const Duration(milliseconds: 300)),
          child: ListView(children: [for (var i = 0; i < 20; i++) ListTile(title: Text('推文 $i'))]),
        ),
      ),
    );
    await tester.pump();
    final semantics = tester.ensureSemantics();
    key.currentState!.show();
    await _run(tester, const Duration(milliseconds: 600));
    expect(key.currentState!.showsDone, isTrue);
    expect(find.byKey(const ValueKey('halftone-refresh-done')), findsOneWidget);
    expect(find.bySemanticsLabel('已刷新'), findsOneWidget, reason: 'Read out once refreshed');
    expect(_doodle(tester, 'refresh-done')!.isMoving, isTrue);
    await _run(tester, const Duration(milliseconds: 600));
    expect(_doodle(tester, 'refresh-done')!.isMoving, isFalse, reason: 'The check is drawn once');
    await _run(tester, const Duration(milliseconds: 1000));
    expect(find.byKey(const ValueKey('halftone-refresh-done')), findsNothing, reason: 'Gone after a moment');
    expect(tester.hasRunningAnimations, isFalse);
    semantics.dispose();
  });

  group('no action glyph is cut at the right edge', () {
    for (final width in [320.0, 360.0]) {
      testWidgets('on a ${width.toInt()}dp phone', (tester) async {
        ignoreImageErrors();
        final feed = TweetFeedController();
        addTearDown(feed.dispose);
        await pumpShotApp(tester, _feed(feed, _chains('vars-2a4d9c').take(4).toList()));
        tester.view.physicalSize = Size(width * 3, 2340);
        await settleShot(tester);
        await tester.pump();
        final rows = find.byType(HalftoneActionRow);
        expect(rows, findsWidgets);
        var saves = 0;
        for (final row in rows.evaluate()) {
          final rowFinder = find.byWidget(row.widget);
          final rowRect = tester.getRect(rowFinder);
          if (rowRect.bottom > 2340 / 3) continue;
          final state = tester.state<HalftoneActionRowState>(rowFinder);
          final fadeAt = state.fadeFrom == null ? double.infinity : rowRect.left + state.fadeFrom!;
          final first = find.descendant(of: rowFinder, matching: find.byType(HalftoneIcon)).first;
          expect(tester.getRect(first).left, greaterThanOrEqualTo(rowRect.left - .5),
              reason: 'The first glyph is not shaved on the left either');
          for (final glyph in find.descendant(of: rowFinder, matching: find.byType(HalftoneIcon)).evaluate()) {
            final r = tester.getRect(find.byWidget(glyph.widget).first);
            if (r.left >= rowRect.right) continue; // scrolled out of sight
            if (r.right > rowRect.right + .5) {
              expect(r.left, greaterThanOrEqualTo(fadeAt - .5),
                  reason: 'A glyph straddling the edge is ghosted whole from its own left, never cut while opaque');
            }
          }
          final save = find.descendant(of: rowFinder, matching: find.byIcon(Icons.bookmark_border));
          if (width == 360 && save.evaluate().isNotEmpty) {
            final r = tester.getRect(save.first);
            expect(r.right, lessThanOrEqualTo(rowRect.right + .5), reason: 'At 360dp the save icon fits whole');
            expect(r.right, lessThanOrEqualTo(fadeAt + .5), reason: 'and is fully drawn, not ghosted');
            saves++;
          }
        }
        if (width == 360) expect(saves, greaterThan(0));
        expect(tester.takeException(), isNull);
        if (width == 320) await saveShot(tester, '65_action_bar_320dp');
      });
    }

    testWidgets('only an action straddling the edge is ghosted', (tester) async {
      Widget bar(double w) => SizedBox(
            width: w,
            child: HalftoneActionRow(children: [
              for (var i = 0; i < 4; i++) SizedBox(width: 60, height: 44, child: Text('$i')),
            ]),
          );
      await pumpShotApp(tester, Scaffold(body: Center(child: bar(400))));
      await tester.pump();
      await tester.pump();
      expect(tester.state<HalftoneActionRowState>(find.byType(HalftoneActionRow)).fadeFrom, isNull,
          reason: 'Everything fits: nothing fades');
      await pumpShotApp(tester, Scaffold(body: Center(child: bar(200))));
      await tester.pump();
      await tester.pump();
      // Content 240px shifted 5px left in a 200px bar: the 4th action (175–235) straddles the edge
      expect(tester.state<HalftoneActionRowState>(find.byType(HalftoneActionRow)).fadeFrom, closeTo(175, .5));
    });
  });

  // -------------------------------------------------------------------------
  // Screenshots 57–67
  // -------------------------------------------------------------------------

  testWidgets('57 switches spark, radios pulse', (tester) async {
    final on = ValueNotifier(false);
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '开关与单选', showBack: false),
        body: ValueListenableBuilder<bool>(
          valueListenable: on,
          builder: (context, v, _) => ListView(children: [
            _Cell('开关 · 打开时网点喷出', Row(children: [HalftoneSwitch(value: v, onChanged: (_) {}), const SizedBox(width: 24), HalftoneSwitch(value: !v, onChanged: (_) {})])),
            _Cell('单选 · 选中时方环脉冲', Row(children: [HalftoneRadioMark(selected: v), const SizedBox(width: 24), HalftoneRadioMark(selected: !v)])),
            _Cell('行距预览', const HalftoneLineSpacingPreview(prefKey: optionTweetsLineHeight)),
            _Cell('文字页签 · 落点', HalftoneTextTabs<int>(options: const [(0, '全部'), (1, '喜欢'), (2, '文件夹')], value: v ? 1 : 0, onChanged: (_) {})),
            _Cell('底栏切换轨迹', SizedBox(height: 10, child: HalftoneNavTrail(index: v ? 2 : 0, count: 3))),
          ]),
        ),
      ),
    );
    await tester.pump();
    on.value = true;
    PrefService.of(tester.element(find.byType(HalftoneLineSpacingPreview)), listen: false)
        .set(optionTweetsLineHeight, 'relaxed');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(_doodle(tester, 'switch-spark')!.isMoving, isTrue);
    expect(_doodle(tester, 'radio-pulse')!.isMoving, isTrue);
    expect(tester.takeException(), isNull);
    await saveShot(tester, '57_switch_radio_tabs');
    await _run(tester, const Duration(milliseconds: 1200));
    expect(_anyMoving(tester), isFalse);
  });

  testWidgets('58 light to dark: the dot wipe', (tester) async {
    ignoreImageErrors();
    final dark = ValueNotifier(false);
    final feed = TweetFeedController();
    addTearDown(feed.dispose);
    final chains = _chains('vars-2a4d9c').take(3).toList();
    await pumpShotApp(
      tester,
      ValueListenableBuilder<bool>(
        valueListenable: dark,
        builder: (context, d, _) => Theme(
          data: buildHalftoneTheme(d ? Brightness.dark : Brightness.light),
          child: HalftoneThemeWipe(child: _feed(feed, chains)),
        ),
      ),
    );
    await settleShot(tester);
    dark.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 230));
    final wipe = tester.state<HalftoneThemeWipeState>(find.byType(HalftoneThemeWipe));
    expect(wipe.isWiping, isTrue);
    expect(_doodle(tester, 'theme-wipe')!.isMoving, isTrue);
    await saveShot(tester, '58_theme_wipe');
    await _run(tester, const Duration(milliseconds: 900));
    expect(wipe.isWiping, isFalse, reason: 'Gone once played');
  });

  testWidgets('59 refresh done', (tester) async {
    ignoreImageErrors();
    final feed = TweetFeedController();
    addTearDown(feed.dispose);
    await pumpShotApp(tester, _feed(feed, _chains('vars-2a4d9c').take(3).toList()));
    await settleShot(tester);
    final gesture = await tester.startGesture(tester.getCenter(find.byType(CustomScrollView)));
    for (var i = 0; i < 18; i++) {
      await gesture.moveBy(const Offset(0, 22));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    final done = find.byKey(const ValueKey('halftone-refresh-done'));
    for (var i = 0; i < 40 && done.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await _run(tester, const Duration(milliseconds: 250));
    if (done.evaluate().isNotEmpty) await saveShot(tester, '59_refresh_done');
    expect(done, findsOneWidget, reason: 'A real feed refresh ends with the plate');
    await _run(tester, const Duration(milliseconds: 1600));
    expect(done, findsNothing);
  });

  testWidgets('60 poll, translation, show more', (tester) async {
    final n = GlobalKey<_HarnessState>();
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '推文内', showBack: false),
        body: _Harness(
          (c, k) => ListView(children: [
            _Cell('投票 · 网点前沿填充', Column(children: [
              SizedBox(height: 40, child: HalftonePollBar(value: .64, fill: Halftone.of(c).accent.withValues(alpha: .28), track: Halftone.of(c).soft)),
              const SizedBox(height: 8),
              SizedBox(height: 40, child: HalftonePollBar(value: .36, fill: Halftone.of(c).line, track: Halftone.of(c).soft)),
            ])),
            _Cell('翻译完成 · 网点环绕落红块', Row(children: [
              const HalftoneIcon(Icons.translate, size: 24),
              const SizedBox(width: 12),
              HTranslateMark(key: ValueKey(k), translated: true, play: k > 0, size: 24),
            ])),
            _Cell('展开长推文', const ExpandableTweetText(textSpans: [TextSpan(text: '$_long$_long$_long$_long')])),
          ]),
          key: n,
        ),
      ),
    );
    await tester.pump();
    n.currentState!.bump();
    await tester.tap(find.text('点击显示更多'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 330));
    expect(_doodle(tester, 'unfold')!.isMoving, isTrue);
    expect(_doodle(tester, 'poll-bar')!.isMoving, isTrue);
    expect(tester.takeException(), isNull);
    await saveShot(tester, '60_poll_translate_unfold');
    await _run(tester, const Duration(milliseconds: 1200));
    expect(_anyMoving(tester), isFalse);
    expect(_art('unfold'), findsNothing, reason: 'The unfold leaves no gap behind');
  });

  testWidgets('61 image viewer: opening, double tap, pages', (tester) async {
    final pulse = ValueNotifier(0);
    final page = ValueNotifier(0);
    await pumpShotApp(
      tester,
      Scaffold(
        backgroundColor: const Color(0xFF0F0F0E),
        body: Stack(fit: StackFit.expand, children: [
          Center(child: Container(width: 300, height: 220, color: const Color(0xFF3A3936))),
          const Positioned.fill(child: HalftoneStageOpen(stage: Color(0xFF0F0F0E))),
          ValueListenableBuilder<int>(
              valueListenable: pulse,
              builder: (_, p, _) => p == 0
                  ? const SizedBox.shrink()
                  : Positioned(left: 220, top: 380, child: HalftoneTapPulse(key: ValueKey(p)))),
          Positioned(
            top: 60,
            left: 0,
            right: 0,
            child: Center(
                child: ValueListenableBuilder<int>(
                    valueListenable: page, builder: (_, i, _) => HalftonePageDots(index: i, count: 4))),
          ),
        ]),
      ),
      brightness: Brightness.dark,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    pulse.value = 1;
    page.value = 2;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_doodle(tester, 'stage-open')!.isMoving, isTrue);
    expect(_doodle(tester, 'tap-pulse')!.isMoving, isTrue);
    expect(_doodle(tester, 'page-dots')!.isMoving, isTrue);
    await saveShot(tester, '61_viewer_open_pulse_pages');
    await _run(tester, const Duration(milliseconds: 900));
    expect(_anyMoving(tester), isFalse);
  });

  testWidgets('62 toasts with drawings', (tester) async {
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '提示', showBack: false),
        body: Builder(builder: (context) {
          final h = Halftone.of(context);
          return ListView(children: [
            for (final kind in HalftoneSnackKind.values)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Container(
                  color: h.ink,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: DefaultTextStyle(
                    style: HalftoneType.body(h.bg, size: 13),
                    child: HalftoneSnackContent(kind, switch (kind) {
                      HalftoneSnackKind.copied => '链接已复制',
                      HalftoneSnackKind.saved => '已保存媒体',
                      HalftoneSnackKind.error => '保存失败：网络错误',
                      HalftoneSnackKind.imported => '数据导入成功',
                      HalftoneSnackKind.exported => '数据已导出到 quax-2026-11-22.json',
                      HalftoneSnackKind.muted => '已静音 @someone',
                    }),
                  ),
                ),
              ),
          ]);
        }),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(tester.takeException(), isNull);
    await saveShot(tester, '62_toast_drawings');
    await _run(tester, const Duration(milliseconds: 900));
    expect(_anyMoving(tester), isFalse);
  });

  testWidgets('63 saved empty, subscriptions empty, profile picture, share', (tester) async {
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '空状态与资料', showBack: false),
        body: ListView(children: [
          const HalftoneEmpty(artwork: HalftoneSavedEmptyArt(), title: '收藏', message: '你还没有收藏任何推文'),
          EmptySubscriptions(
              icon: Icons.people, message: '还没有订阅任何账号', actionIcon: Icons.add, actionLabel: '导入', onAction: () {}),
          _Cell('资料页头像 · 网点印出 / 分享', Row(children: [
            const HalftoneAvatarReveal(size: 90, child: ColoredBox(color: Color(0xFF6B8FB5))),
            const SizedBox(width: 24),
            HShareArcButton(icon: const HalftoneIcon(Icons.share), onPressed: () {}),
          ])),
        ]),
      ),
    );
    await tester.pump();
    await tester.tap(find.byType(HShareArcButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 380));
    expect(tester.takeException(), isNull);
    await saveShot(tester, '63_empty_saved_subs_avatar');
    await _run(tester, const Duration(milliseconds: 3400));
    expect(_anyMoving(tester), isFalse);
  });

  testWidgets('64 settings in dark: switch and radios', (tester) async {
    final on = ValueNotifier(false);
    await pumpShotApp(
      tester,
      Scaffold(
        appBar: const HalftoneAppBar(title: '设置 · 深色', showBack: false),
        body: ValueListenableBuilder<bool>(
          valueListenable: on,
          builder: (context, v, _) => ListView(children: [
            _Cell('触感反馈', HalftoneSwitch(value: v, onChanged: (_) {})),
            _Cell('正文行距', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [HalftoneRadioMark(selected: !v), const SizedBox(width: 10), const Text('标准')]),
              const SizedBox(height: 10),
              Row(children: [HalftoneRadioMark(selected: v), const SizedBox(width: 10), const Text('宽松')]),
            ])),
            const _Cell('预览', HalftoneLineSpacingPreview(prefKey: optionTweetsLineHeight)),
            const _Cell('提示', HalftoneSnackArt(HalftoneSnackKind.imported)),
          ]),
        ),
      ),
      brightness: Brightness.dark,
    );
    await tester.pump();
    on.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(tester.takeException(), isNull);
    await saveShot(tester, '64_settings_dark');
    await _run(tester, const Duration(milliseconds: 1200));
  });

  testWidgets('66 dark feed at 360dp: the save icon whole', (tester) async {
    ignoreImageErrors();
    final feed = TweetFeedController();
    addTearDown(feed.dispose);
    await pumpShotApp(tester, _feed(feed, _chains('vars-2a4d9c').take(6).toList()), brightness: Brightness.dark);
    await settleShot(tester);
    expect(tester.takeException(), isNull);
    await saveShot(tester, '66_feed_dark_save_whole');
  });

  testWidgets('67 reduced motion: the round 11 drawings at rest', (tester) async {
    await pumpShotApp(
      tester,
      HalftoneMotion(
        disabled: true,
        child: Scaffold(
          appBar: const HalftoneAppBar(title: '关闭动画', showBack: false),
          body: Builder(
            builder: (c) => ListView(children: [
              _Cell('开关 / 单选', Row(children: [HalftoneSwitch(value: true, onChanged: (_) {}), const SizedBox(width: 20), const HalftoneRadioMark(selected: true)])),
              _Cell('投票', SizedBox(height: 32, child: HalftonePollBar(value: .5, fill: Halftone.of(c).accent.withValues(alpha: .28), track: Halftone.of(c).soft))),
              const _Cell(
                  '翻译',
                  Stack(children: [
                    HalftoneIcon(Icons.translate, size: 24),
                    HTranslateMark(translated: true, size: 24),
                  ])),
              const _Cell('收藏空状态', HalftoneSavedEmptyArt(width: 96)),
              _Cell('提示', Row(children: [for (final k in HalftoneSnackKind.values) Padding(padding: const EdgeInsets.only(right: 14), child: HalftoneSnackArt(k))])),
              const _Cell('订阅空状态', HalftoneFrameDraw(child: HalftoneIcon(Icons.people))),
            ]),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_anyMoving(tester), isFalse);
    expect(tester.hasRunningAnimations, isFalse);
    await saveShot(tester, '67_reduced_motion_r11');
  });
}
