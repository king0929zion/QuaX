import 'dart:convert';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/settings.dart';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/motion_kit.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/utils/urls.dart';

class SettingsAboutFragment extends StatelessWidget {
  final String appVersion;

  const SettingsAboutFragment({super.key, required this.appVersion});

  Future<void> _appInfo(BuildContext context) async {
    var packageInfo = await PackageInfo.fromPlatform();
    Map<String, Object>? metadata;

    if (Platform.isAndroid && context.mounted) {
      if (context.mounted) {
        metadata = {
          'locale': Localizations.localeOf(context).languageCode,
          'os': 'android',
        };
      }
    } else {
      if (context.mounted) {
        metadata = {
          'abis': [],
          'locale': Localizations.localeOf(context).languageCode,
          'os': 'ios',
          'version': packageInfo.buildNumber,
        };
      }

      if (context.mounted) {
        showHalftoneDialog(
            context: context,
            builder: (context) {
              var content = JsonEncoder.withIndent(' ' * 2).convert(metadata);

              return AlertDialog(
                  actions: [
                    TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: Text(L10n.of(context).ok)),
                  ],
                  title: Text(L10n.of(context).app_info),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      Text(content, style: const TextStyle(fontFamily: 'monospace'))
                    ],
                  ));
            });
      }
    }
  }

  @override
  Widget build(BuildContext context) => HalftoneSettingsGroup(
      number: 1,
      rule: false,
      title: L10n.of(context).app_info,
      children: settingsAboutTiles(context, appVersion));
}

/// The rows of the about group. A long press on the version shows the app info.
List<Widget> settingsAboutTiles(BuildContext context, String appVersion) => [
      HalftoneSettingsTile(
        glyph: HSettingIcons.version,
        title: Text(L10n.of(context).version),
        value: Text(appVersion),
        onLongPress: () => SettingsAboutFragment(appVersion: appVersion)._appInfo(context),
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: appVersion));

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(L10n.of(context).copied_version_to_clipboard),
            ));
          }
        },
      ),
      HalftoneSettingsTile(
        glyph: HSettingIcons.contribute,
        title: Text(L10n.of(context).contribute),
        subtitle: Text(L10n.of(context).help_make_fritter_even_better),
        chevron: true,
        onTap: () => openUri(context, 'https://github.com/teskann/quax'),
      ),
      HalftoneSettingsTile(
        glyph: HSettingIcons.bug,
        title: Text(L10n.of(context).report_a_bug),
        subtitle: Text(L10n.of(context).let_the_developers_know_if_something_is_broken),
        chevron: true,
        onTap: () => openUri(context, 'https://github.com/teskann/quax/issues'),
      ),
      HalftoneSettingsTile(
        glyph: HSettingIcons.discord,
        title: Text(L10n.of(context).join_our_discord),
        subtitle: Text(L10n.of(context).chat_with_the_community),
        chevron: true,
        onTap: () => openUri(context, discordInviteUrl),
      ),
      HalftoneSettingsTile(
        glyph: HSettingIcons.licenses,
        title: Text(L10n.of(context).licenses),
        subtitle: Text(L10n.of(context).all_the_great_software_used_by_fritter),
        chevron: true,
        onTap: () => showLicensePage(
            context: context,
            applicationName: L10n.of(context).fritter,
            applicationVersion: appVersion,
            applicationLegalese: L10n.of(context).released_under_the_mit_license,
            applicationIcon: Container(
              margin: const EdgeInsets.all(12),
              child: Image.asset(
                'assets/icon.png',
                height: 48.0,
                width: 48.0,
              ),
            )),
      ),
    ];
