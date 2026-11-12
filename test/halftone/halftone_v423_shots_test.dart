// Screenshots of the screens QuaX v4.22.0 and v4.23.0 added or redid, drawn in Halftone: the subscriptions page and
// its selection, the group editor and its appearance sheet, the groups sheet, an X list, the Lists search tab, a
// community, and the download of a recorded space.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/client/client.dart';
import 'package:quax/community/community_screen.dart';
import 'package:quax/constants.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/lists/_header.dart';
import 'package:quax/lists/x_list_screen.dart';
import 'package:quax/main.dart' show setTimeagoLocales;
import 'package:quax/search/search.dart';
import 'package:quax/space/space_model.dart';
import 'package:quax/space/space_screen.dart';
import 'package:quax/subscriptions/_list.dart';
import 'package:quax/subscriptions/_selection.dart';
import 'package:quax/subscriptions/group_appearance_sheet.dart';
import 'package:quax/subscriptions/group_editor.dart';
import 'package:quax/subscriptions/subscriptions.dart';

import '../community/pump_community.dart' show community;
import '../group/open_feed.dart' show useFreshDatabase;
import '../lists/pump_list.dart';
import '../pump_route.dart' show mockOfX;
import '../space/recorded_spaces.dart';
import '../subscriptions/fixtures.dart';
import '../tweet/pump_tweets.dart' show pumpUntilLoaded;
import 'shot_harness.dart';

UserSubscription _account(String id, String name, String handle, {bool verified = false, bool inFeed = true}) =>
    UserSubscription(
      id: id,
      screenName: handle,
      name: name,
      profileImageUrlHttps: 'https://pbs.twimg.com/profile_images/$id/$handle.png',
      verified: verified,
      createdAt: DateTime(2026, 3, int.parse(id) % 27 + 1),
      inFeed: inFeed,
    );

final _flutter = _account('11', 'Flutter', 'FlutterDev', verified: true);
final _dart = _account('12', 'Dart', 'dart_lang', verified: true);
final _lucide = _account('13', 'Lucide 图标', 'lucide_icons');
final _ibm = _account('14', 'IBM Plex', 'ibmplex', inFeed: false);
final _swiss = _account('15', '瑞士平面设计', 'swiss_type');
final _search = SearchSubscription(id: 'halftone print', createdAt: DateTime(2026, 4));
final _community = CommunitySubscription(id: 'c1', name: 'Flutter 社区', bannerUrl: null, createdAt: DateTime(2026, 5));
final _list = ListSubscription(id: 'l1', name: '字体设计师', bannerUrl: null, createdAt: DateTime(2026, 6));

/// Stores the subscriptions and three groups: two with a color, one without.
Future<Map<String, String>> _storeSubscriptions(WidgetTester tester) async => (await tester.runAsync(() async {
  await follow([_flutter, _dart, _lucide, _ibm, _swiss, _search, _community, _list]);
  return {
    'dev': await createGroup('开发', [_flutter, _dart, _community], color: Colors.blue),
    'type': await createGroup('字体', [_ibm, _swiss, _list, _lucide], color: Colors.red),
    'read': await createGroup('稍后读', [_search]),
  };
}))!;

Future<void> _openSubscriptions(WidgetTester tester, {Brightness brightness = Brightness.light}) async {
  await pumpShotApp(
    tester,
    SubscriptionsScreen(scrollController: ScrollController()),
    brightness: brightness,
    prefs: {...subscriptionPrefDefaults},
    aboveApp: withSubscriptionModels(),
  );
  await pumpUntilFound(tester, find.widgetWithText(SubscriptionRow, 'Flutter'));
  await settleShot(tester);
}

/// [screen] pushed over a blank page as the route [name], so that it leads back as in the app.
Widget _pushed(Widget screen, String name, Object arguments) => Navigator(
  onGenerateInitialRoutes: (_, _) => [
    MaterialPageRoute(builder: (_) => const Scaffold()),
    MaterialPageRoute(settings: RouteSettings(name: name, arguments: arguments), builder: (_) => screen),
  ],
);

void main() {
  useFreshDatabase();

  setUpAll(() async {
    HttpOverrides.global = ShotImageHttpOverrides();
    await loadShotFonts();
    setTimeagoLocales();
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

  testWidgets('17 subscriptions', (tester) async {
    ignoreImageErrors();
    await _storeSubscriptions(tester);
    await _openSubscriptions(tester);
    expect(find.byType(SubscriptionRow), findsWidgets, reason: 'The followed accounts should be listed');
    await saveShot(tester, '17_subscriptions');
  });

  testWidgets('18 subscriptions, selecting, dark', (tester) async {
    ignoreImageErrors();
    await _storeSubscriptions(tester);
    await _openSubscriptions(tester, brightness: Brightness.dark);
    await tester.longPress(find.widgetWithText(SubscriptionRow, 'Flutter'));
    await tester.tap(find.widgetWithText(SubscriptionRow, 'Dart'));
    await settleShot(tester, frames: 6);
    expect(find.byType(SelectionAppBar), findsOneWidget, reason: 'A long press should start a selection');
    await saveShot(tester, '18_subscriptions_selecting_dark');
  });

  testWidgets('19 groups sheet', (tester) async {
    ignoreImageErrors();
    await _storeSubscriptions(tester);
    await _openSubscriptions(tester);
    await tester.longPress(find.widgetWithText(SubscriptionRow, 'Flutter'));
    await tester.tap(find.widgetWithText(SubscriptionRow, 'IBM Plex'));
    await tester.pump();
    await tester.tap(find.byTooltip(L10n.current.add_to_groups));
    await settleShot(tester, frames: 10);
    await saveShot(tester, '19_add_to_groups_sheet');
  });

  /// Opens the editor of a group as the app does: a long press on its tile, once the subscriptions are loaded.
  Future<void> openEditor(WidgetTester tester, String group) async {
    await _storeSubscriptions(tester);
    await _openSubscriptions(tester);
    await tester.longPress(find.text(group).first);
    await pumpUntilFound(tester, find.byType(AppearanceButton));
    await settleShot(tester);
  }

  testWidgets('20 group editor', (tester) async {
    ignoreImageErrors();
    await openEditor(tester, '字体');
    expect(find.byType(GroupEditorScreen), findsOneWidget);
    await saveShot(tester, '20_group_editor');
  });

  testWidgets('21 group appearance sheet', (tester) async {
    ignoreImageErrors();
    await openEditor(tester, '字体');
    await tester.tap(find.byType(AppearanceButton));
    await settleShot(tester, frames: 10);
    await saveShot(tester, '21_group_appearance_sheet');
  });

  testWidgets('21b group editor, searching, dark', (tester) async {
    ignoreImageErrors();
    await _storeSubscriptions(tester);
    await _openSubscriptions(tester, brightness: Brightness.dark);
    await tester.longPress(find.text('开发').first);
    await pumpUntilFound(tester, find.byType(AppearanceButton));
    await settleShot(tester);
    await tester.enterText(find.byType(TextField).last, 'f');
    await settleShot(tester, frames: 6);
    await saveShot(tester, '21b_group_editor_search_dark');
  });

  testWidgets('22 X list', (tester) async {
    ignoreImageErrors();
    Twitter.client = mockOfX();
    await pumpShotApp(
      tester,
      _pushed(const XListScreen(), routeList, XListScreenArguments(recordedListId)),
    );
    await pumpUntilLoaded(tester);
    await settleShot(tester);
    expect(find.byType(XListHeader), findsOneWidget, reason: 'The recorded list should load');
    await saveShot(tester, '22_x_list');
  });

  testWidgets('23 search, lists tab', (tester) async {
    ignoreImageErrors();
    Twitter.client = mockOfX();
    final query = listSearchPages().first.variables['rawQuery'] as String;
    await pumpShotApp(
      tester,
      _pushed(const ResultsScreen(), routeSearch, SearchArguments(SearchTab.lists, query: query)),
    );
    await pumpUntilLoaded(tester);
    await settleShot(tester);
    await saveShot(tester, '23_search_lists');
  });

  testWidgets('24 community', (tester) async {
    ignoreImageErrors();
    Twitter.client = mockOfX();
    await pumpShotApp(
      tester,
      _pushed(const CommunityScreen(), routeCommunity, CommunityScreenArguments(community.id)),
    );
    await pumpUntilLoaded(tester);
    await settleShot(tester);
    await saveShot(tester, '24_community');
  });

  testWidgets('25 recorded space, downloading', (tester) async {
    ignoreImageErrors();
    Twitter.client = mockOfX();
    addTearDown(SpaceModel.forgetKnownSpaces);
    addTearDown(SpaceDownloadModel.forgetDownloads);
    final space = spaceOf(recordedSpace(hasPlayableRecording));
    await pumpShotApp(
      tester,
      _pushed(const SpaceScreen(), routeSpace, SpaceScreenArguments(space.id)),
    );
    await pumpUntilLoaded(tester);
    await settleShot(tester);
    expect(find.byIcon(Icons.download), findsOneWidget, reason: 'An ended space with a recording can be saved');
    await saveShot(tester, '25_space_download');
    // The download under way, drawn in place of the button
    SpaceDownloadModel.of(space).update(const DownloadProgress(0.42));
    await settleShot(tester, frames: 4);
    expect(find.byIcon(Icons.download), findsNothing, reason: 'The progress takes the place of the button');
    await saveShot(tester, '26_space_downloading');
  });
}
