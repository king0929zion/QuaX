import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/user.dart';

/// The small square photos of a few accounts, such as members or followers, a little over each other, each framed by
/// a ring of the page so that they stay apart.
class Facepile extends StatelessWidget {
  final List<String> urls;

  const Facepile({super.key, required this.urls});

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        children: urls
            .take(5)
            .map(
              (url) => Align(
                widthFactor: 0.75,
                child: Container(
                  padding: const EdgeInsets.all(1.5),
                  color: Halftone.of(context).bg,
                  child: UserAvatar(uri: url, size: 22),
                ),
              ),
            )
            .toList(growable: false),
      ),
    );
  }
}
