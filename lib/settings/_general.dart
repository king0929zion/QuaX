import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/settings.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/home/_feed.dart';
import 'package:quax/home/home_screen.dart';
import 'package:quax/profile/profile.dart';
import 'package:quax/utils/iterables.dart';
import 'package:logging/logging.dart';
import 'package:pref/pref.dart';
import 'package:quax/ui/labeled_pref.dart';

class SettingLocale {
  final String code;
  final String name;

  SettingLocale(this.code, this.name);

  factory SettingLocale.fromLocale(Locale locale) {
    var code = locale.toLanguageTag().replaceAll('-', '_');
    var name = LocaleNamesLocalizationsDelegate.nativeLocaleNames[code] ?? code;

    return SettingLocale(code, name);
  }
}

/// The languages offered, the system one first, then by native name.
List<HalftoneChoice<String>> languageChoices() => [
      HalftoneChoice(optionLocaleDefault, L10n.current.system),
      ...L10n.delegate.supportedLocales
          .map((e) => SettingLocale.fromLocale(e))
          .sorted((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()))
          .map((e) => HalftoneChoice(e.code, e.name))
    ];

/// The name of the language stored in the locale pref.
String languageLabel(BuildContext context, String? code) {
  if (code == null || code == optionLocaleDefault) return L10n.of(context).system;
  return LocaleNamesLocalizationsDelegate.nativeLocaleNames[code] ?? code;
}

Widget languagePicker() => HalftonePrefChoice<String>(
      glyph: HSettingIcons.language,
      title: L10n.current.language,
      subtitle: L10n.current.language_subtitle,
      pref: optionLocale,
      choices: languageChoices(),
    );

class SettingsGeneralFragment extends StatelessWidget {
  static final log = Logger('SettingsGeneralFragment');

  const SettingsGeneralFragment({super.key});

  PrefDialog _createShareBaseDialog(BuildContext context, BasePrefService prefs) {
    var mediaQuery = MediaQuery.of(context);

    final controller = TextEditingController(text: prefs.get(optionShareBaseUrl));

    return PrefDialog(
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(L10n.of(context).cancel)),
          TextButton(
              onPressed: () async {
                await prefs.set(optionShareBaseUrl, controller.text);

                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
              child: Text(L10n.of(context).save))
        ],
        title: Text(L10n.of(context).share_base_url),
        children: [
          SizedBox(
            width: mediaQuery.size.width,
            child: TextFormField(
              controller: controller,
              decoration: const InputDecoration(hintText: 'https://x.com'),
            ),
          )
        ]);
  }

  @override
  Widget build(BuildContext context) {
    var prefs = PrefService.of(context);

    final l10n = L10n.of(context);

    return Scaffold(
      appBar: HalftoneAppBar(title: L10n.current.general),
      body: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom), children: [
        HalftoneSettingsGroup(
          number: 1,
          rule: false,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.behaviour),
          children: [
            languagePicker(),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.updates,
                title: Text(l10n.should_check_for_updates_label),
                pref: optionShouldCheckForUpdates,
                subtitle: Text(l10n.should_check_for_updates_description),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.confirmClose,
                title: Text(l10n.option_confirm_close_label),
                subtitle: Text(l10n.option_confirm_close_description),
                pref: optionConfirmClose,
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.embeddedBrowser,
                title: Text(l10n.option_open_links_in_embedded_browser_label),
                subtitle: Text(l10n.option_open_links_in_embedded_browser_description),
                pref: optionOpenLinksInEmbeddedBrowser,
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.screenshots,
                title: Text(l10n.disable_screenshots),
                subtitle: Text(l10n.disable_screenshots_hint),
                pref: optionDisableScreenshots,
              ),
            ),
          ],
        ),
        HalftoneSettingsGroup(
          number: 2,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.reading),
          children: [
            HalftonePrefChoice<String>(
                glyph: HSettingIcons.defaultTab,
                title: l10n.default_tab,
                subtitle: l10n.which_tab_is_shown_when_the_app_opens,
                pref: optionHomeInitialTab,
                choices: defaultHomePages.map((e) => HalftoneChoice(e.id, e.titleBuilder(context))).toList()),
            HalftonePrefChoice<String>(
                glyph: HSettingIcons.feedTab,
                title: l10n.default_feed_tab,
                subtitle: l10n.default_feed_tab_description,
                pref: optionHomeDefaultFeedTab,
                choices: feedTabs.map((e) => HalftoneChoice(e.id.name, e.titleBuilder(context))).toList()),
            HalftonePrefChoice<String>(
                glyph: HSettingIcons.profileTab,
                title: l10n.default_profile_tab,
                subtitle: l10n.default_profile_tab_description,
                pref: optionDefaultProfileTab,
                choices: profileTabs.map((e) => HalftoneChoice(e.id.name, e.titleBuilder(context))).toList()),
            HalftonePrefValue<String>(
              pref: optionShareBaseUrl,
              builder: (context, url) => HalftoneSettingsTile(
                glyph: HSettingIcons.shareUrl,
                title: Text(l10n.share_base_url),
                subtitle: Text(l10n.share_base_url_description),
                value: url == null || url.isEmpty ? null : Text(Uri.tryParse(url)?.host ?? url),
                chevron: true,
                onTap: () => showHalftoneDialog<bool>(
                  context: context,
                  builder: (_) => PrefService(service: prefs, child: _createShareBaseDialog(context, prefs)),
                ),
              ),
            ),
          ],
        ),
      ]),
    );
  }
}
