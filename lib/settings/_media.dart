import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:pref/pref.dart';
import 'package:quax/ui/labeled_pref.dart';

class SettingsMediaFragment extends StatelessWidget {
  const SettingsMediaFragment({super.key});

  @override
  Widget build(BuildContext context) {
    var prefs = PrefService.of(context);

    final l10n = L10n.of(context);
    List<HalftoneChoice<String>> qualityChoices() => [
          HalftoneChoice('thumb', l10n.quality_low),
          HalftoneChoice('small', l10n.quality_medium),
          HalftoneChoice('medium', l10n.quality_high),
          HalftoneChoice('large', l10n.quality_maximum),
        ];

    return Scaffold(
      appBar: HalftoneAppBar(title: L10n.current.media),
      body: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom), children: [
        HalftoneSettingsGroup(
          number: 1,
          rule: false,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.display),
          children: [
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.manualMedia,
                pref: optionMediaDisableAutoload,
                title: Text(l10n.load_media_manually),
                subtitle: Text(l10n.load_media_manually_description),
              ),
            ),
            HalftonePrefChoice<String>(
                glyph: HSettingIcons.imageQuality,
                title: l10n.image_quality,
                subtitle: l10n.save_bandwidth_using_smaller_images,
                pref: optionImageQuality,
                choices: qualityChoices()),
            HalftonePrefChoice<int>(
                glyph: HSettingIcons.gridColumns,
                title: l10n.media_grid_columns,
                subtitle: l10n.media_grid_columns_description,
                pref: optionMediaGridColumns,
                choices: [for (var count in [1, 2, 3, 4, 5]) HalftoneChoice(count, '$count')]),
          ],
        ),
        HalftoneSettingsGroup(
          number: 2,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.video),
          children: [
            HalftonePrefChoice<String>(
                glyph: HSettingIcons.videoQuality,
                title: l10n.video_quality,
                subtitle: l10n.video_quality_description,
                pref: optionMediaVideoQuality,
                choices: qualityChoices()),
            HalftonePrefChoice<int>(
                glyph: HSettingIcons.prefetch,
                title: l10n.video_prefetch,
                subtitle: l10n.video_prefetch_description,
                pref: optionMediaVideoPrefetchSeconds,
                choices: [
                  HalftoneChoice(0, l10n.video_prefetch_unlimited),
                  for (var seconds in [1, 5, 15, 30, 60]) HalftoneChoice(seconds, l10n.video_prefetch_seconds(seconds)),
                ]),
          ],
        ),
        HalftoneSettingsGroup(
          number: 3,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.playback),
          children: [
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.mute,
                pref: optionMediaDefaultMute,
                title: Text(l10n.mute_videos),
                subtitle: Text(l10n.mute_video_description),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.loop,
                pref: optionMediaDefaultLoop,
                title: Text(l10n.loop_videos),
                subtitle: Text(l10n.loop_videos_description),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.autoplay,
                pref: optionMediaDefaultAutoPlay,
                title: Text(l10n.autoplay_videos),
                subtitle: Text(l10n.autoplay_videos_description),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.background,
                pref: optionMediaBackgroundPlayback,
                title: Text(l10n.allow_background_play),
                subtitle: Text(l10n.allow_background_play_description),
              ),
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.otherApps,
                pref: optionMediaAllowBackgroundPlayOtherApps,
                title: Text(l10n.allow_background_play_other_apps),
                subtitle: Text(l10n.allow_background_play_other_apps_description),
              ),
            ),
          ],
        ),
        HalftoneSettingsGroup(
          number: 4,
          title: L10n.current.download,
          children: [DownloadTypeSetting(prefs: prefs)],
        ),
      ]),
    );
  }
}

class DownloadTypeSetting extends StatefulWidget {
  final BasePrefService prefs;

  const DownloadTypeSetting({super.key, required this.prefs});

  @override
  DownloadTypeSettingState createState() => DownloadTypeSettingState();
}

class DownloadTypeSettingState extends State<DownloadTypeSetting> {
  @override
  Widget build(BuildContext context) {
    var downloadPath = widget.prefs.get<String>(optionDownloadPath) ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HalftonePrefChoice<String>(
          glyph: HSettingIcons.download,
          onChange: (value) {
            setState(() {});
          },
          title: L10n.current.download_handling,
          subtitle: L10n.current.download_handling_description,
          pref: optionDownloadType,
          choices: [
            HalftoneChoice(optionDownloadTypeAsk, L10n.current.download_handling_type_ask),
            HalftoneChoice(optionDownloadTypeDirectory, L10n.current.download_handling_type_directory),
          ],
        ),
        if (widget.prefs.get(optionDownloadType) == optionDownloadTypeDirectory) ...[
          const HalftoneSettingsDivider(),
          HalftoneSettingsTile(
            glyph: HSettingIcons.folder,
            onTap: () async {
              // Downloads are written with dart:io, which cannot use the content:// URI of pickDirectory().
              // ignore: deprecated_member_use
              String? directoryPath = await FilePicker.getDirectoryPath();

              if (directoryPath == null) {
                return;
              }
              // TODO: Gross. Figure out how to re-render automatically when the preference changes
              setState(() {
                widget.prefs.set(optionDownloadPath, directoryPath);
              });
            },
            title: Text(L10n.current.download_path),
            subtitle: Text(
              downloadPath.isEmpty ? L10n.current.not_set : downloadPath,
            ),
            value: Text(L10n.current.choose),
            chevron: true,
          ),
        ],
      ],
    );
  }
}
