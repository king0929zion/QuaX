import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/ui/locale_fallback.dart';

/// A short form of [count] in the language of the app, as in 4.9K.
String formatCount(int count) => NumberFormat.compact(locale: formattingLocale()).format(count);

/// A number in bold, then what it counts, as in "42 Members".
class CountLabel extends StatelessWidget {
  final int count;
  final String label;

  /// Shows the number in the main color, to say that the label can be tapped.
  final bool tappable;

  const CountLabel({super.key, required this.count, required this.label, this.tappable = false});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    // The number in mono (accent when it opens something), then the word
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: formatCount(count),
            style: HalftoneType.mono(tappable ? h.accent : h.ink, size: 13.5, weight: FontWeight.w600),
          ),
          TextSpan(text: ' $label'),
        ],
      ),
      style: HalftoneType.body(h.mute, size: 13.5, height: 1.3),
    );
  }
}
