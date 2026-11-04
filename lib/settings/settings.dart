import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/constants.dart';
import 'package:quax/settings/_about.dart';
import 'package:quax/settings/_accessibility.dart';
import 'package:quax/settings/_account.dart';
import 'package:quax/settings/_data.dart';
import 'package:quax/settings/_general.dart';
import 'package:quax/settings/_home.dart';
import 'package:quax/settings/_media.dart';
import 'package:quax/settings/_posts.dart';
import 'package:quax/settings/_theme.dart';
import 'package:package_info_plus/package_info_plus.dart';

String _summary(List<String> parts) => parts.map((p) => p.replaceAll(RegExp(r'[?？]\s*$'), '')).join(' · ');

void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

class SettingsScreen extends StatefulWidget {
  final String? initialPage;

  const SettingsScreen({super.key, this.initialPage});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  PackageInfo _packageInfo = PackageInfo(appName: '', packageName: '', version: '', buildNumber: '');

  @override
  void initState() {
    super.initState();

    Future.microtask(() async {
      var packageInfo = await PackageInfo.fromPlatform();

      setState(() {
        _packageInfo = packageInfo;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    var key = widget.key ?? const Key("Settings");
    var appVersion = 'v${_packageInfo.version}+${_packageInfo.buildNumber}';

    final h = Halftone.of(context);
    final l10n = L10n.of(context);
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return Scaffold(
      body: CustomScrollView(slivers: [
        HalftoneLargeTitleSliver(
          title: L10n.of(context).settings,
          meta: HalftoneMeta(text: appVersion),
          leading: canPop
              ? IconButton(
                  icon: const HIcon(HIcons.back, size: 22),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.maybePop(context))
              : null,
        ),
        SliverPadding(
        padding: EdgeInsets.only(bottom: 24.0 + MediaQuery.of(context).padding.bottom),
        sliver: SliverList.list(
        children: [
          Container(height: 2, color: h.ink),
          HalftoneSettingsGroup(
            number: 1,
            rule: false,
            title: halftoneSettingsLabel(context, HalftoneSettingsLabel.reading),
            children: [
              HalftoneSettingsTile(
                glyph: HSettingIcons.general,
                title: Text(l10n.general),
                subtitle: Text(_summary([l10n.language, l10n.should_check_for_updates_label, l10n.default_tab])),
                value: HalftonePrefValue<String>(pref: optionLocale, builder: (context, v) => Text(languageLabel(context, v))),
                chevron: true,
                onTap: () => _open(context, const SettingsGeneralFragment()),
              ),
              HalftoneSettingsTile(
                glyph: HSettingIcons.posts,
                title: Text(l10n.tweets),
                subtitle: Text(_summary([l10n.use_absolute_timestamp, l10n.hide_sensitive_tweets, l10n.customize_action_bar])),
                chevron: true,
                onTap: () => _open(context, const SettingsPostsFragment()),
              ),
              HalftoneSettingsTile(
                glyph: HSettingIcons.media,
                title: Text(l10n.media),
                subtitle: Text(_summary([l10n.image_quality, l10n.video_quality, l10n.download_handling])),
                chevron: true,
                onTap: () => _open(context, const SettingsMediaFragment()),
              ),
              HalftoneSettingsTile(
                glyph: HSettingIcons.home,
                title: Text(l10n.home),
                subtitle: Text(l10n.reset_home_pages),
                chevron: true,
                onTap: () => _open(context, const SettingsHomeFragment()),
              ),
            ],
          ),
          HalftoneSettingsGroup(
            number: 2,
            title: halftoneSettingsLabel(context, HalftoneSettingsLabel.appearance),
            children: [
              HalftoneSettingsTile(
                glyph: HSettingIcons.theme,
                title: Text(l10n.theme),
                subtitle: Text(_summary([l10n.theme_mode, l10n.true_black, l10n.show_navigation_labels])),
                value: HalftonePrefValue<String>(pref: optionThemeMode, builder: (context, v) => Text(themeModeLabel(context, v))),
                chevron: true,
                onTap: () => _open(context, const SettingsThemeFragment()),
              ),
              HalftoneSettingsTile(
                glyph: HSettingIcons.accessibility,
                title: Text(l10n.accessibility),
                subtitle: Text(_summary([l10n.text_scale_factor, l10n.disable_animations])),
                chevron: true,
                onTap: () => _open(context, const SettingsAccessibilityFragment()),
              ),
            ],
          ),
          HalftoneSettingsGroup(
            number: 3,
            title: halftoneSettingsLabel(context, HalftoneSettingsLabel.account),
            children: [
              HalftoneSettingsTile(
                glyph: HSettingIcons.account,
                title: Text(l10n.account),
                subtitle: Text(l10n.add_account),
                chevron: true,
                onTap: () => openAccountSettings(context, key: key),
              ),
            ],
          ),
          HalftoneSettingsGroup(
            number: 4,
            title: l10n.data,
            children: settingsDataTiles(context),
          ),
          HalftoneSettingsGroup(
            number: 5,
            title: halftoneSettingsLabel(context, HalftoneSettingsLabel.about),
            children: settingsAboutTiles(context, appVersion),
          ),
        ],
      ))]),
    );
  }
}
