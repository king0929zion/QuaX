import 'package:dart_twitter_api/twitter_api.dart' show User;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pref/pref.dart';
import 'package:quax/client/client.dart';
import 'package:quax/constants.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/tweet/mute_filter.dart';
import 'package:quax/tweet/muted_chain.dart';
import 'package:quax/tweet/paginated_tweet_list.dart';
import 'package:quax/tweet/tweet.dart';

import '../ui/pump_app.dart';
import 'pump_tweets.dart';

TweetWithCard post(String id, String text, String handle) => TweetWithCard()
  ..idStr = id
  ..fullText = text
  ..displayTextRange = [0, text.length]
  ..createdAt = DateTime(2026, 1, 1)
  ..replyCount = 0
  ..retweetCount = 0
  ..quoteCount = 0
  ..favoriteCount = 0
  ..user = (User()
    ..idStr = 'u$id'
    ..name = handle
    ..screenName = handle);

TweetChain chainOf(TweetWithCard tweet) => TweetChain(id: tweet.idStr!, tweets: [tweet], isPinned: false);

void main() {
  group('Round 9: profiles and one-tap mute', () {
    test("Should let a profile owner's posts through, and keep folding the rest", () {
      final filter = MuteFilter(words: ['spoiler'], accounts: ['@Owner', 'other']).allowing('owner');
      expect(filter.matchChain(chainOf(post('1', 'hello', 'Owner'))), isNull, reason: 'The owner is allowed');
      expect(filter.matchChain(chainOf(post('2', 'hello', 'other')))?.reason, '@other');
      expect(filter.matchChain(chainOf(post('3', 'a spoiler', 'Owner')))?.reason, 'spoiler',
          reason: 'Muted words still apply to the owner');
    });

    test('Should add an account once, ignoring case, and give back the list before', () {
      final prefs = PrefServiceCache(defaults: {optionMutedAccounts: 'bot'});
      expect(addMutedAccount(prefs, '@Someone'), 'bot');
      expect(prefs.get<String>(optionMutedAccounts), 'bot\nSomeone');
      addMutedAccount(prefs, 'someone');
      expect(prefs.get<String>(optionMutedAccounts), 'bot\nSomeone', reason: 'No duplicate');
    });
  });

  group('Stored lists', () {
    test('Should read one entry per line, without blanks', () {
      expect(readMuteList(' spoiler \n\n@bot\n  '), ['spoiler', '@bot']);
      expect(readMuteList(null), isEmpty);
    });

    test('Should drop duplicates ignoring case, keeping the first one', () {
      expect(writeMuteList(['Spoiler', 'crypto', 'spoiler', ' ']), 'Spoiler\ncrypto');
    });

    test('Should reduce what is typed for an account to its handle', () {
      expect(normalizeMutedAccount(' @SomeOne '), 'SomeOne');
      expect(normalizeMutedAccount('https://x.com/someone/status/1'), 'someone');
      expect(normalizeMutedAccount('twitter.com/someone'), 'someone');
      expect(normalizeMutedAccount('someone'), 'someone');
    });
  });

  group('Matching', () {
    final filter = MuteFilter(words: ['Spoiler'], accounts: ['@Bot']);

    test('Should match a word anywhere in the text, ignoring case', () {
      expect(filter.matchTweet(post('1', 'No SPOILERS please', 'alice'))?.reason, 'Spoiler');
      expect(filter.matchTweet(post('2', 'Nothing to see', 'alice')), isNull);
    });

    test('Should match an account by its handle, ignoring case', () {
      expect(filter.matchTweet(post('3', 'Hello', 'bot'))?.reason, '@bot');
    });

    test('Should match what a post reposts or quotes', () {
      final repost = post('4', 'RT', 'alice')..retweetedStatusWithCard = post('5', 'hello', 'BOT');
      expect(filter.matchTweet(repost)?.reason, '@BOT');
      final quote = post('6', 'Look', 'alice')..quotedStatusWithCard = post('7', 'a spoiler inside', 'carol');
      expect(filter.matchTweet(quote)?.reason, 'Spoiler');
    });

    test('Should hide a whole conversation when one of its posts is muted', () {
      final chain = TweetChain(id: 'c', tweets: [post('8', 'fine', 'alice'), post('9', 'spoiler', 'carol')], isPinned: false);
      expect(filter.matchChain(chain)?.reason, 'Spoiler');
    });

    test('Should match nothing when empty', () {
      expect(MuteFilter().matchTweet(post('10', 'spoiler', 'bot')), isNull);
    });
  });

  group('In a feed', () {
    setUp(() {
      // No haptics channel in tests
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
      HalftoneHaptics.enabled = true;
    });

    Future<TweetFeedController> pumpFeed(WidgetTester tester, {bool applyMuteFilter = true}) async {
      final feed = TweetFeedController();
      addTearDown(feed.dispose);
      await pumpInApp(
        tester,
        withAppModels(PaginatedTweetList(
          feed: feed,
          loadPage: (cursor) async => (
            chains: [chainOf(post('1', 'Big spoiler ahead', 'alice')), chainOf(post('2', 'A normal post', 'carol'))],
            nextCursor: null,
          ),
          username: null,
          firstPageErrorPrefix: (l10n) => 'Unable to load',
          newPageErrorPrefix: (l10n) => 'Unable to load more',
          emptyMessage: 'Nothing here',
          applyMuteFilter: applyMuteFilter,
        )),
        settle: false,
        prefs: {optionMutedWords: 'spoiler', optionMutedAccounts: ''},
      );
      await pumpUntilLoaded(tester);
      return feed;
    }

    testWidgets('Should fold a muted post into one line, and show it on tap', (tester) async {
      await pumpFeed(tester);
      expect(find.byType(MutedChainRow), findsOneWidget, reason: 'The post with the muted word should be folded');
      expect(find.text('Muted · spoiler'), findsOneWidget, reason: 'The row should say which word muted it');
      expect(find.text('A normal post'), findsOneWidget, reason: 'Other posts should show as usual');
      expect(tester.getSize(find.byType(MutedChainRow)).height, greaterThanOrEqualTo(48),
          reason: 'The row is a touch target');

      await tester.tap(find.byType(MutedChainRow));
      await pumpUntilLoaded(tester);
      expect(find.byType(MutedChainRow), findsNothing, reason: 'Tapping the row should show the post');
      expect(find.byType(TweetTile), findsNWidgets(2));
    });

    testWidgets('Should not fold anything in search results', (tester) async {
      await pumpFeed(tester, applyMuteFilter: false);
      expect(find.byType(MutedChainRow), findsNothing);
    });
  });
}
