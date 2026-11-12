import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/halftone/icons.dart';

/// A tile with a banner, such as a community or a list. With no banner, it shows [icon].
class BannerTile extends StatelessWidget {
  final String? bannerUrl;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const BannerTile({
    super.key,
    required this.bannerUrl,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final banner = bannerUrl;
    final h = Halftone.of(context);
    // `.row2` with a square banner: flat, a hairline below, the counts in mono
    return ListTile(
      shape: Border(bottom: BorderSide(color: h.line)),
      leading: SizedBox.square(
        dimension: 48,
        child: ColoredBox(
          color: h.soft,
          child: banner == null
              ? Center(child: HalftoneIcon(icon, size: 22, color: h.ink))
              : ExtendedImage.network(banner, fit: BoxFit.cover),
        ),
      ),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, style: HalftoneType.mono(h.mute, size: 11.5), maxLines: 2, overflow: TextOverflow.ellipsis),
      onTap: onTap,
    );
  }
}
