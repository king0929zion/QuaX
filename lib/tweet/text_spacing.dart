import 'package:pref/pref.dart';
import 'package:quax/constants.dart';

/// How much the "line spacing" preference adds to the line height of post text: compact, standard or relaxed.
double tweetLineHeightDelta(String? spacing) => switch (spacing) {
      'compact' => -.2,
      'relaxed' => .25,
      _ => 0,
    };

/// The line height of post text whose standard is [standard], following the preference.
double tweetLineHeight(BasePrefService prefs, double standard) {
  String? spacing;
  try {
    spacing = prefs.get<String>(optionTweetsLineHeight);
  } catch (_) {
    spacing = null;
  }
  return standard + tweetLineHeightDelta(spacing);
}
