import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/tweet/_media.dart';

/// The app bar of a community or a list. It shows the banner. When the banner scrolls away, it shows the name.
class BannerAppBar extends StatelessWidget {
  static const _bannerHeight = 160.0;

  final String name;
  final String? bannerUrl;
  final bool innerBoxIsScrolled;

  const BannerAppBar({super.key, required this.name, required this.bannerUrl, required this.innerBoxIsScrolled});

  @override
  Widget build(BuildContext context) {
    final url = bannerUrl;
    final h = Halftone.of(context);
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final collapsed = constraints.scrollOffset > _bannerHeight - kHalftoneBarHeight;
        return SliverAppBar(
          pinned: true,
          expandedHeight: _bannerHeight,
          forceElevated: innerBoxIsScrolled,
          automaticallyImplyLeading: false,
          // Over the banner, back sits on a square of the page so that it reads on any picture
          leading: canPop
              ? Center(
                  child: Material(
                    color: collapsed ? Colors.transparent : h.bg,
                    child: IconButton(
                      icon: HalftoneIcon(Icons.arrow_back_ios_new, size: 18, color: h.ink),
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.maybePop(context),
                    ),
                  ),
                )
              : null,
          // The hairline shows once the banner is gone
          shape: collapsed ? Border(bottom: BorderSide(color: h.line)) : const Border(),
          title: collapsed
              ? Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: HalftoneType.title(h.ink, size: 15))
              : null,
          flexibleSpace: FlexibleSpaceBar(
            // Without a picture, the Halftone banner: an ink field, an accent disc and a hairline
            background: url == null
                ? HalftoneBanner(height: _bannerHeight + MediaQuery.paddingOf(context).top)
                : HeaderBanner(url: url, name: name),
          ),
        );
      },
    );
  }
}

/// A banner that opens full screen when tapped.
class HeaderBanner extends StatelessWidget {
  final String url;
  final String name;

  const HeaderBanner({super.key, required this.url, required this.name});

  void _openFullScreen(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          TweetMediaView(initialIndex: 0, media: [createMediaFromUrl(url, null)], username: name, tweetMedia: false),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: L10n.of(context).profile_banner,
    child: GestureDetector(
      onTap: () => _openFullScreen(context),
      child: ExtendedImage.network(url, fit: BoxFit.cover),
    ),
  );
}
