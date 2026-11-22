import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/halftone/icons.dart';
import 'package:pref/pref.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/utils/urls.dart';
import 'package:share_plus/share_plus.dart';
import 'package:quax/halftone/motion_art_r11.dart';

/// Shares a link to a page of X, such as `/i/lists/1`. The link uses the domain chosen in the settings.
class ShareLinkButton extends StatelessWidget {
  final String path;

  const ShareLinkButton({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    final link = '${shareBaseUrlOf(PrefService.of(context))}$path';
    // Round 11: dots arc out of the icon when it is pressed
    return HShareArcButton(
      icon: HalftoneIcon(Icons.share, color: Halftone.of(context).ink, semanticLabel: L10n.of(context).share),
      onPressed: () => SharePlus.instance.share(ShareParams(text: link)),
    );
  }
}
