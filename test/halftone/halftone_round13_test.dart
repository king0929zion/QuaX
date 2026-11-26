// Round 13: merge of upstream v4.24.2, which fixed requests failing because X changed how it signs them (#435, #438).
// The Halftone layer must never touch the request path: these tests pin the signing code to upstream's bytes, check
// that nothing Halftone ships reaches into it, and replay the recorded x.com files through the fixed frame lookup with
// extra look-alike elements on the page (the exact shape of the bug). With HALFTONE_SHOTS set, the timeline is drawn
// to PNG (77–78) on the merged code.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:quax/client/client.dart';
import 'package:quax/client/x_client_transaction_id/client_transaction.dart';
import 'package:quax/group/feed_limit.dart';
import 'package:quax/group/feed_refresh_controller.dart';
import 'package:quax/halftone/texture.dart';
import 'package:quax/halftone/theme.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/main.dart' show setTimeagoLocales;
import 'package:quax/tweet/paginated_tweet_list.dart';

import '../fixtures.dart';
import 'shot_harness.dart';

const _fixtures = 'test/fixtures/XClientTransactionId';

/// SHA-256 of each file as tagged upstream in v4.24.2. Halftone keeps these byte for byte; when a later upstream
/// release changes one of them, take upstream's file and update its hash here in the same merge.
const _upstreamV4242 = {
  'lib/client/x_client_transaction_id/client_transaction.dart':
      '009e24d562a3e6a3ff1e0f67465bfa5f881ef9fec0685b10911dac55e952afc7',
  'lib/client/x_client_transaction_id/client_transaction_id_exception.dart':
      'aebdbad1902c30eccc70de86b66b16325e7f345ae4127f20383bc3d8ff91c61b',
  'lib/client/x_client_transaction_id/constants.dart':
      '6ea908ecb7b526068da7d2956f24c48cf11935566002b91b267645f376052c62',
  'lib/client/x_client_transaction_id/cubic_curve.dart':
      'bdddaa1e8294d45d82f53ed6baf14be311a0e5af3995cc660414e43e7a79127c',
  'lib/client/x_client_transaction_id/interpolate.dart':
      '4fa1fba69d733b7786a09fa8d94f2b6d5a5323422a8003a9c131fde62807d293',
  'lib/client/x_client_transaction_id/rotation.dart':
      '4ceb8198e05221acddad2045657ee62dc606ef672f92b3b3acb4e907eb388d1d',
  'lib/client/x_client_transaction_id/utils.dart':
      'b5cf7a068caed48de9803b446c56d977d5df115dc9f391d53d36194750951f31',
  'lib/client/headers.dart': 'f70ce04ab09c847c11848d532986eb85e2c0665aa171812dcc65e5be0c379ed2',
  'lib/client/chrome.dart': 'ee0d195d33ea7b1f37cb022f864f1c90ed04125ad9efa222f34dfb64038baf67',
  'lib/client/client.dart': '3dd18e1e8966cff04e0f5ff2368029c9c2d7d1c3c8fb60caaba53023453902f4',
  'lib/client/client_regular_account.dart': '15a94656be66b2c2ee1f07bccf5dffb727a6db07a18f6909e7c86cae6c631582',
  'lib/client/client_unauthenticated.dart': '344ec24ed781e4b2892d8a8877b4d71be6b8bcf6ae87913692f7fac95f1e54f6',
  'android/app/src/main/kotlin/com/teskann/quax/WebViewUserAgentMetadata.kt':
      '90e97df8aeeb20cefa16efaff1d8c4a14474006cbf2e91041c3dbb454b4ce3f7',
};

List<int> _payloadOf(String transactionId) {
  final bytes = base64.decode(base64.normalize(transactionId));
  return bytes.skip(1).map((byte) => byte ^ bytes.first).toList();
}

Future<String> _replay(Uri uri) async {
  final index = jsonDecode(File('$_fixtures/sources.json').readAsStringSync()) as Map<String, dynamic>;
  return File('$_fixtures/${index['$uri']}').readAsStringSync();
}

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

Iterable<File> _dartFilesUnder(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

void main() {
  for (final entry in _upstreamV4242.entries) {
    test('Should keep ${entry.key} exactly as upstream v4.24.2 ships it', () {
      final digest = sha256.convert(File(entry.key).readAsBytesSync()).toString();
      expect(digest, entry.value,
          reason: 'Request signing and request headers are upstream code: a Halftone edit here can make X reject '
              'every request. Take the file from upstream instead');
    });
  }

  test('Should not reach into the request path from the Halftone layer', () {
    for (final file in _dartFilesUnder('lib/halftone')) {
      final source = file.readAsStringSync();
      expect(source.contains('package:quax/client/'), isFalse, reason: '${file.path} imports client code');
      expect(source.toLowerCase().contains('x-client-transaction-id'), isFalse, reason: file.path);
    }
  });

  test('Should set the x-client-transaction-id header only in lib/client', () {
    for (final file in _dartFilesUnder('lib')) {
      if (file.path.replaceAll('\\', '/').contains('lib/client/')) continue;
      expect(file.readAsStringSync().toLowerCase().contains("'x-client-transaction-id'"), isFalse,
          reason: '${file.path} writes the signing header itself instead of going through TwitterHeaders');
    }
  });

  group('With look-alike loading-x-anim elements added to the page (#435)', () {
    final expected = jsonDecode(File('$_fixtures/expected.json').readAsStringSync()) as Map<String, dynamic>;
    final now = DateTime.fromMillisecondsSinceEpoch(expected['nowMs'] as int);

    Future<ClientTransaction> decoyed() async {
      final sources = await ClientTransaction.fetchSources(fetch: _replay);
      expect(sources.homePageHtml.contains('id="loading-x-anim-css"'), isTrue,
          reason: 'The recorded page should carry the style that broke the old lookup');
      const decoys = '<div id="loading-x-anim-decoy"><svg><g></g><g><path d="M 0 0 C 9 9 9 9 9 9"></path></g></svg>'
          '</div><style id="loading-x-anim-extra"></style>';
      return ClientTransaction.fromSources(
        homePageHtml: sources.homePageHtml.replaceFirst('<body>', '<body>$decoys'),
        signFileText: sources.signFileText,
      );
    }

    for (final testCase in (expected['cases'] as List).cast<Map<String, dynamic>>()) {
      test('Should still sign ${testCase['method']} ${testCase['path']} like x.com', () async {
        final transaction = await decoyed();
        expect(
          _payloadOf(transaction.generateTransactionId(testCase['method'] as String, testCase['path'] as String,
              now: now)),
          _payloadOf(testCase['transactionId'] as String),
        );
      });
    }
  });

  group('Screenshots', () {
    setUpAll(() async {
      HttpOverrides.global = ShotImageHttpOverrides();
      await loadShotFonts();
      setTimeagoLocales();
    });
    tearDownAll(() => HttpOverrides.global = null);

    setUp(() {
      HalftonePaperCache.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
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

    for (final (n, name, brightness) in [
      (77, 'feed_v4242_light', Brightness.light),
      (78, 'feed_v4242_dark', Brightness.dark),
    ]) {
      testWidgets('$n $name', (tester) async {
        ignoreImageErrors();
        final feed = TweetFeedController();
        addTearDown(feed.dispose);
        await pumpShotApp(
          tester,
          Theme(
            data: buildHalftoneTheme(brightness),
            child: HalftonePaper(
              child: _feed(feed, _chains('vars-2a4d9c').take(4).toList(),
                  header: const FeedLimitWarning(loadedSubscriptions: 50, totalSubscriptions: 132)),
            ),
          ),
          brightness: brightness,
        );
        await settleShot(tester);
        expect(find.byKey(const ValueKey('halftone-paper')), findsOneWidget);
        expect(find.byType(PaginatedTweetList), findsOneWidget);
        await saveShot(tester, '${n}_$name');
      });
    }
  });
}
