// Local mute filter: hides posts by word or by account, on this device only. Nothing is sent to X.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/halftone/widgets.dart' show showHalftoneToast;
import 'package:quax/client/client.dart';
import 'package:quax/constants.dart';
import 'package:quax/halftone/motion_art_r11.dart';

/// Splits a stored list (one entry per line) into its entries.
List<String> readMuteList(String? stored) =>
    (stored ?? '').split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

/// Stores a list as one entry per line, dropping blanks and duplicates (ignoring case), in the given order.
String writeMuteList(Iterable<String> entries) {
  final seen = <String>{};
  final kept = <String>[];
  for (final e in entries.map((e) => e.trim())) {
    if (e.isEmpty || !seen.add(e.toLowerCase())) continue;
    kept.add(e);
  }
  return kept.join('\n');
}

/// An account as typed by the user ("@Name ", "name", "x.com/name"), reduced to its handle without the @.
String normalizeMutedAccount(String input) {
  var s = input.trim();
  final url = RegExp(r'^(?:https?://)?(?:www\.)?(?:x|twitter)\.com/([A-Za-z0-9_]+)').firstMatch(s);
  if (url != null) s = url.group(1)!;
  if (s.startsWith('@')) s = s.substring(1);
  return s.trim();
}

/// Why a post is muted: the word or the @account that matched.
class MuteMatch {
  final String reason;

  const MuteMatch(this.reason);
}

class MuteFilter {
  final List<String> words;
  final List<String> accounts;

  late final List<String> _lowerWords = words.map((w) => w.toLowerCase()).toList();
  late final Set<String> _lowerAccounts = accounts.map((a) => normalizeMutedAccount(a).toLowerCase()).toSet();

  MuteFilter({this.words = const [], this.accounts = const []});

  factory MuteFilter.fromPrefs(BasePrefService prefs) {
    String? read(String key) {
      try {
        return prefs.get<String>(key);
      } catch (_) {
        return null;
      }
    }

    return MuteFilter(words: readMuteList(read(optionMutedWords)), accounts: readMuteList(read(optionMutedAccounts)));
  }

  bool get isEmpty => words.isEmpty && accounts.isEmpty;

  /// The same filter, letting [handle]'s own posts through: on a profile, the owner's posts are what was asked for,
  /// while muted words and the other muted accounts they repost or quote still fold.
  MuteFilter allowing(String? handle) {
    if (handle == null) return this;
    final h = normalizeMutedAccount(handle).toLowerCase();
    return MuteFilter(words: words, accounts: accounts.where((a) => normalizeMutedAccount(a).toLowerCase() != h).toList());
  }

  /// The first rule that hides [tweet]: its author, the author of what it reposts or quotes, or a word of their text.
  MuteMatch? matchTweet(TweetWithCard tweet) {
    if (isEmpty) return null;
    for (final t in [tweet, tweet.retweetedStatusWithCard, tweet.quotedStatusWithCard]) {
      if (t == null) continue;
      final handle = t.user?.screenName;
      if (handle != null && _lowerAccounts.contains(handle.toLowerCase())) return MuteMatch('@$handle');
    }
    if (_lowerWords.isEmpty) return null;
    for (final t in [tweet, tweet.retweetedStatusWithCard, tweet.quotedStatusWithCard]) {
      if (t == null) continue;
      final text = (t.noteText ?? t.fullText ?? t.text ?? '').toLowerCase();
      if (text.isEmpty) continue;
      for (var i = 0; i < _lowerWords.length; i++) {
        if (text.contains(_lowerWords[i])) return MuteMatch(words[i]);
      }
    }
    return null;
  }

  /// The rule that hides a chain: any of its posts muted hides the whole conversation.
  MuteMatch? matchChain(TweetChain chain) {
    if (isEmpty) return null;
    for (final tweet in chain.tweets) {
      final match = matchTweet(tweet);
      if (match != null) return match;
    }
    return null;
  }
}

/// Adds [handle] to the muted accounts (once, ignoring case) and returns the list as it was before.
String addMutedAccount(BasePrefService prefs, String handle) {
  final before = prefs.get<String>(optionMutedAccounts) ?? '';
  prefs.set(optionMutedAccounts, writeMuteList([...readMuteList(before), normalizeMutedAccount(handle)]));
  return before;
}

/// The "Mute @author" of the more menu: mutes in one tap, then offers to undo in the toast.
void muteAuthor(BuildContext context, String handle) {
  final prefs = PrefService.of(context, listen: false);
  final s = HalftoneStrings.of(context);
  final before = addMutedAccount(prefs, handle);
  unawaited(HalftoneHaptics.light());
  showHalftoneToast(context, s.mutedAuthor(normalizeMutedAccount(handle)),
      action: s.undo, onAction: () => prefs.set(optionMutedAccounts, before), kind: HalftoneSnackKind.muted);
}
