import 'package:material_ui/material_ui.dart';

/// The action bar of a post in a feed (round 11).
///
/// The actions sit in one row, shifted 5px (the feed buttons' own padding) so the first glyph lines up with the text
/// without its left side being clipped (the old 10px shift against 8px padding shaved 2px off the reply bubble), and
/// scroll sideways when they do not fit. Before, the row simply faded over its last 28px, so on a narrow phone the action straddling the edge (the
/// save icon at 360dp) showed with its right side cut off. Now the row knows where each action is: when one straddles
/// the edge, the whole of it is ghosted (35% fading to nothing) from its own left side, so it reads as "more this way"
/// and never as a glyph cut in half; every action that fits stays fully drawn. The feed also tightens the counted
/// buttons so that, at 360dp, reply · repost · like · views · save all fit.
class HalftoneActionRow extends StatefulWidget {
  final List<Widget> children;

  const HalftoneActionRow({super.key, required this.children});

  @override
  State<HalftoneActionRow> createState() => HalftoneActionRowState();
}

class HalftoneActionRowState extends State<HalftoneActionRow> {
  static const double _shift = 5;
  static const double _overhang = 4;

  final List<GlobalKey> _keys = [];
  final GlobalKey _rowKey = GlobalKey();
  final ScrollController _scroll = ScrollController();

  /// Where, from the left of the bar, the ghosting starts (the left side of the action straddling the right edge), or
  /// null when every action on screen is whole.
  double? get fadeFrom => _fadeFrom;
  double? _fadeFrom;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _measure() {
    if (!mounted) return;
    final row = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    if (row == null || !row.hasSize || !_scroll.hasClients) return;
    final viewport = _scroll.position.viewportDimension;
    final offset = _scroll.offset;
    double? fade;
    for (final key in _keys) {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final left = box.localToGlobal(Offset.zero, ancestor: row).dx - offset - _shift;
      final right = left + box.size.width;
      // Every footer button keeps at least 5px of padding round its glyph, so running up to 4px past the edge cuts
      // nothing that is drawn; only an action reaching further is ghosted
      if (right > viewport + _overhang && left < viewport) {
        fade = left.clamp(0.0, viewport);
        break;
      }
    }
    if (fade != _fadeFrom) setState(() => _fadeFrom = fade);
  }

  bool _onScroll(Notification n) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return false;
  }

  @override
  Widget build(BuildContext context) {
    while (_keys.length < widget.children.length) {
      _keys.add(GlobalKey());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final fade = _fadeFrom;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        if (fade == null || bounds.width <= 0) {
          return const LinearGradient(colors: [Colors.white, Colors.white]).createShader(bounds);
        }
        final f = (fade / bounds.width).clamp(0.0, .999);
        return LinearGradient(
          colors: const [Colors.white, Colors.white, Color(0x59FFFFFF), Color(0x00FFFFFF)],
          stops: [0, f, f + .0005, 1],
        ).createShader(bounds);
      },
      child: ClipRect(
        child: Transform.translate(
          offset: const Offset(-_shift, 0),
          child: NotificationListener<Notification>(
            onNotification: (n) => n is ScrollNotification || n is ScrollMetricsNotification ? _onScroll(n) : false,
            child: SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(key: _rowKey, children: [
                for (final (i, child) in widget.children.indexed) KeyedSubtree(key: _keys[i], child: child),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
