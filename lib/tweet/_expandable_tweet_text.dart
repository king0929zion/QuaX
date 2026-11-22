import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/motion_art_r11.dart';
import 'package:quax/halftone/tokens.dart';
import 'package:quax/generated/l10n.dart';

class ExpandableTweetText extends StatefulWidget {
  final List<InlineSpan> textSpans;
  final VoidCallback? onTap;
  final int? maxLines;

  const ExpandableTweetText({
    super.key,
    required this.textSpans,
    this.onTap,
    this.maxLines = 8,
  });

  @override
  ExpandableTweetTextState createState() => ExpandableTweetTextState();
}

class ExpandableTweetTextState extends State<ExpandableTweetText> {
  bool _isExpanded = false;

  /// Round 11: shows the unfolding dots for a moment after "show more" is tapped.
  bool _unfolding = false;
  Timer? _unfoldTimer;

  @override
  void dispose() {
    _unfoldTimer?.cancel();
    super.dispose();
  }

  void _expand() {
    final animate = !Halftone.reduceMotion(context);
    setState(() {
      _isExpanded = true;
      _unfolding = animate;
    });
    if (!animate) return;
    _unfoldTimer?.cancel();
    _unfoldTimer = Timer(const Duration(milliseconds: 720), () {
      if (mounted) setState(() => _unfolding = false);
    });
  }

  bool _textIsTruncated(double maxWidth) {
    if (!mounted) return false;

    if (widget.maxLines == null) return false;

    final painter = TextPainter(
      text: TextSpan(style: DefaultTextStyle.of(context).style, children: widget.textSpans),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.of(context).textScaler,
    );

    painter.layout(maxWidth: maxWidth);
    final res = painter.computeLineMetrics().length > widget.maxLines!;
    painter.dispose();

    return res;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textIsTruncated = _textIsTruncated(constraints.maxWidth);
        // With animations off there is no AnimatedSize at all: at zero duration it re-dirtied itself during layout
        final duration = Halftone.duration(context, HalftoneDurations.expand);
        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_isExpanded && textIsTruncated)
              ShaderMask(
                shaderCallback: (bounds) {
                  return LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black,
                      Colors.black,
                      Colors.black,
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.6, 0.8, 1.0],
                  ).createShader(bounds);
                },
                blendMode: BlendMode.dstIn,
                child: SelectableText.rich(
                  TextSpan(children: widget.textSpans),
                  scrollPhysics: NeverScrollableScrollPhysics(),
                  maxLines: widget.maxLines,
                  style: DefaultTextStyle
                      .of(context)
                      .style,
                  onTap: widget.onTap,
                ),
              )
            else
              SelectableText.rich(
                TextSpan(children: widget.textSpans),
                scrollPhysics: NeverScrollableScrollPhysics(),
                maxLines: _isExpanded || !textIsTruncated ? null : widget.maxLines,
                onTap: widget.onTap,
              ),
            if (_unfolding) const Padding(padding: EdgeInsets.only(top: 6), child: HalftoneUnfold()),
            if (!_isExpanded && textIsTruncated)
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: _expand,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, left: 2),
                    child: Text(
                      L10n.of(context).clickToShowMore,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
        if (duration == Duration.zero) return body;
        return AnimatedSize(duration: duration, curve: kHalftoneEase, alignment: Alignment.topCenter, child: body);
      },
    );
  }
}
