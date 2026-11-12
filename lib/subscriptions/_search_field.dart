import 'package:material_ui/material_ui.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';

class CompactSearchField extends StatefulWidget {
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool autofocus;

  const CompactSearchField({super.key, required this.onChanged, this.controller, this.autofocus = false});

  @override
  State<CompactSearchField> createState() => _CompactSearchFieldState();
}

class _CompactSearchFieldState extends State<CompactSearchField> {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final h = Halftone.of(context);
    // A square soft field; focused, it takes the 2px ink frame of the Halftone inputs
    return TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      onChanged: widget.onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: l10n.search_your_subscriptions,
        isDense: true,
        filled: true,
        fillColor: h.soft,
        // Centered: the decoration gives its icons a tight 48px box, which would stretch a line glyph
        prefixIcon: Center(widthFactor: 1, heightFactor: 1, child: HalftoneIcon(Icons.search, size: 18, color: h.mute)),
        suffixIcon: ListenableBuilder(
          listenable: _controller,
          builder: (_, _) => _controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(icon: HalftoneIcon(Icons.clear, size: 18, color: h.mute), tooltip: l10n.clear, onPressed: _clear),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
        border: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide.none),
        enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: h.ink, width: 2)),
      ),
    );
  }
}
