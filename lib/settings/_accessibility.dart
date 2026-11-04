import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/ui/labeled_pref.dart';

class SettingsAccessibilityFragment extends StatelessWidget {
  const SettingsAccessibilityFragment({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Scaffold(
      appBar: HalftoneAppBar(title: L10n.current.accessibility),
      body: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom), children: [
        HalftoneSettingsGroup(
          number: 1,
          rule: false,
          title: halftoneSettingsLabel(context, HalftoneSettingsLabel.display),
          children: [
            HalftonePrefSlider(
              glyph: HSettingIcons.textScale,
              title: l10n.text_scale_factor,
              pref: optionTextScaleFactor,
              subtitle: l10n.text_scale_factor_description,
              min: 1.0,
              max: 1.5,
              divisions: 10,
              format: (v) => '${v.toStringAsFixed(2)}×',
            ),
            LabeledPref(
              child: HalftonePrefSwitch(
                glyph: HSettingIcons.animations,
                title: Text(l10n.disable_animations),
                pref: optionDisableAnimations,
                subtitle: Text(l10n.disable_animations_description),
              ),
            ),
          ],
        ),
      ]),
    );
  }
}
