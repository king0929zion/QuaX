import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:pref/pref.dart';
import 'package:quax/settings/_mute.dart';
import 'package:quax/settings/_tweet_actions.dart';
import 'package:quax/tweet/tweet_actions.dart';
import 'package:quax/ui/labeled_pref.dart';

class SettingsPostsFragment extends StatelessWidget {
  const SettingsPostsFragment({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Scaffold(
      appBar: HalftoneAppBar(title: L10n.current.tweets),
      body: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom), children: [
        HalftoneSettingsGroup(
          number: 1,
          rule: false,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.display),
          children: [
            HalftoneSettingsTile(
              glyph: HSettingIcons.actionBar,
              title: Text(l10n.customize_action_bar),
              trailing: parseTweetActions(PrefService.of(context).get<String>(optionTweetActions)).newActions.isEmpty
                  ? null
                  : const NewBadge(),
              chevron: true,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsTweetActionsFragment()),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.absoluteTime,
                pref: optionUseAbsoluteTimestamp,
                title: Text(l10n.use_absolute_timestamp),
                subtitle: Text(l10n.use_absolute_timestamp_description),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.fullText,
                title: Text(l10n.always_show_full_tweet_contents),
                subtitle: Text(l10n.always_show_full_tweet_contents_description),
                pref: alwaysShowFullTweetContents,
              ),
            ),
          ],
        ),
        HalftoneSettingsGroup(
          number: 2,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.behaviour),
          children: [
            const MuteFilterTile(),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.sensitive,
                title: Text(l10n.hide_sensitive_tweets),
                subtitle: Text(l10n.whether_to_hide_tweets_marked_as_sensitive),
                pref: optionTweetsHideSensitive,
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.bias,
                title: Text(l10n.activate_non_confirmation_bias_mode_label),
                pref: optionNonConfirmationBiasMode,
                subtitle: Text(l10n.activate_non_confirmation_bias_mode_description),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.unrelated,
                title: Text(l10n.disable_warnings_for_unrelated_posts_in_feed),
                subtitle: Text(l10n.disable_warnings_for_unrelated_posts_in_feed_description),
                pref: optionDisableWarningsForUnrelatedPostsInFeed,
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.keepFeedPosition,
                title: Text(l10n.keep_feed_position),
                subtitle: Text(l10n.keep_feed_position_description),
                pref: optionKeepFeedOffset,
              ),
            ),
          ],
        ),
      ]),
    );
  }
}
