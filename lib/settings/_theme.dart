import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/halftone/schedule.dart';
import 'package:quax/halftone/strings.dart';
import 'package:intl/intl.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:pref/pref.dart';
import 'package:quax/utils/iterables.dart';
import 'package:quax/ui/labeled_pref.dart';

/// The theme colors offered to the user
Iterable<MapEntry<String, Color>> get selectableThemeColors =>
    themeColors.entries.getRange(0, themeColors.values.length - 1);

String themeColorName(String key) => key == 'accent' ? 'Accent' : toBeginningOfSentenceCase(key)!;

/// The name of the theme mode stored in the theme mode pref.
String themeModeLabel(BuildContext context, String? mode) => switch (mode) {
      'light' => L10n.of(context).light,
      'dark' => L10n.of(context).dark,
      'scheduled' => HalftoneStrings.of(context).scheduled,
      _ => L10n.of(context).system,
    };

class SettingsThemeFragment extends StatelessWidget {
  const SettingsThemeFragment({super.key});

  @override
  Widget build(BuildContext context) {
    final BasePrefService prefs = PrefService.of(context);
    final l10n = L10n.of(context);
    final hs = HalftoneStrings.of(context);

    return Scaffold(
      appBar: HalftoneAppBar(title: L10n.current.theme),
      body: HalftonePrefValue<String>(
        pref: optionThemeMode,
        builder: (context, mode) => ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom), children: [
        HalftoneSettingsGroup(
          number: 1,
          rule: false,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.appearance),
          children: [
            HalftonePrefChoice<String>(
              glyph: HSettingIcons.themeMode,
              title: l10n.theme_mode,
              pref: optionThemeMode,
              choices: [
                HalftoneChoice('system', l10n.system),
                HalftoneChoice('light', l10n.light),
                HalftoneChoice('dark', l10n.dark),
                HalftoneChoice('scheduled', hs.scheduled),
              ],
            ),
            if (mode == 'scheduled') ...[
              HalftonePrefChoice<int>(
                glyph: HSettingIcons.darkFrom,
                title: hs.darkFrom,
                subtitle: hs.darkScheduleHint,
                pref: optionThemeDarkFrom,
                choices: [for (var i = 0; i < 24; i++) HalftoneChoice(i, scheduleHourLabel(i))],
              ),
              HalftonePrefChoice<int>(
                glyph: HSettingIcons.darkUntil,
                title: hs.darkUntil,
                pref: optionThemeDarkUntil,
                choices: [for (var i = 0; i < 24; i++) HalftoneChoice(i, scheduleHourLabel(i))],
              ),
            ],
            HalftonePrefChoice<String>(
              glyph: HSettingIcons.theme,
              title: l10n.theme,
              pref: optionThemeColor,
              choices: [
                HalftoneChoice('accent', themeColorName('accent')),
                ...selectableThemeColors.map((scheme) => HalftoneChoice(scheme.key, themeColorName(scheme.key))),
              ],
            ),
          ],
        ),
        HalftoneSettingsGroup(
          number: 2,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.display),
          children: [
            const TrueBlackPref(),
            HalftonePrefValue<bool>(
              pref: optionThemeTrueBlack,
              builder: (context, trueBlack) => LabeledPref(
                child: HalftonePrefSwitch(
                  glyph: HSettingIcons.cards,
                  title: Text(l10n.true_black_tweet_cards),
                  pref: optionThemeTrueBlackTweetCards,
                  disabled: !(trueBlack ?? prefs.get(optionThemeTrueBlack) ?? false),
                  subtitle: Text(l10n.use_true_black_for_tweet_cards),
                ),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.paper,
                title: Text(HalftoneStrings.of(context).paperTexture),
                pref: optionThemePaperTexture,
                subtitle: Text(HalftoneStrings.of(context).paperTextureHint),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.navLabels,
                title: Text(l10n.show_navigation_labels),
                pref: optionShowNavigationLabels,
              ),
            ),
          ],
        ),
      ]),
      ),
    );
  }
}

class TrueBlackPref extends StatelessWidget {
  /// Without the glyph and the side padding, for the onboarding.
  final bool compact;

  const TrueBlackPref({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final BasePrefService prefs = PrefService.of(context);

    return LabeledPref(
      child: HalftonePrefSwitch(
        glyph: compact ? null : HSettingIcons.trueBlack,
        padding: compact ? const EdgeInsets.symmetric(vertical: 10) : null,
        title: Text(L10n.of(context).true_black),
        pref: optionThemeTrueBlack,
        subtitle: Text(
          L10n.of(context).use_true_black_for_the_dark_mode_theme,
        ),
        onChange: (bool changeValue) {
          prefs.set(optionThemeTrueBlackTweetCards, changeValue);
        },
      ),
    );
  }
}
