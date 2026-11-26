// Halftone chrome: collapsing large-title header, sticky feed tabs, bottom
// navigation with the sliding red indicator, FAB, empty states, section
// labels, rows, segmented control, sheets and toasts.
import 'dart:ui' show ImageFilter;
import 'package:quax/halftone/icons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/doodles.dart';
import 'package:quax/halftone/motion_kit.dart';
import 'package:quax/halftone/motion.dart';
import 'package:quax/halftone/tokens.dart';
import 'package:quax/halftone/motion_art.dart';
import 'package:quax/halftone/motion_art_r11.dart';
import 'package:quax/halftone/texture.dart';

export 'package:quax/halftone/doodles.dart';
export 'package:quax/halftone/motion.dart';
export 'package:quax/halftone/motion_kit.dart';
export 'package:quax/halftone/tokens.dart';

const double kHalftoneBarHeight = 52;
const double kHalftoneTabsHeight = 47; // 2px ink rule + 44px tabs + 1px hairline

// ---------------------------------------------------------------------------
// Large title that collapses into the bar
// ---------------------------------------------------------------------------

/// `.bar` + `.lt` + optional sticky `.ftabs`, as one pinned sliver.
///
/// While the page scrolls, `--p = clamp(scrollTop/46)` drives:
///  * the large title: translateY(-5px·p), opacity 1 − 1.1·p
///  * the bar title: opacity p, translateY((1 − p)·6px)
///  * the bar hairline: opacity p
/// The bar is a 90% plane with a 14px backdrop blur.
class HalftoneLargeTitleSliver extends StatelessWidget {
  final String title;
  final Widget? meta;
  final Widget? leading;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;
  final bool showLargeTitle;

  const HalftoneLargeTitleSliver({
    super.key,
    required this.title,
    this.meta,
    this.leading,
    this.actions = const [],
    this.bottom,
    this.showLargeTitle = true,
  });

  /// Height of the parts that stay pinned, for [ExtendedNestedScrollView.pinnedHeaderSliverHeightBuilder].
  static double pinnedHeight(BuildContext context, {bool withTabs = false}) =>
      MediaQuery.paddingOf(context).top + kHalftoneBarHeight + (withTabs ? kHalftoneTabsHeight : 0);

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final top = MediaQuery.paddingOf(context).top;
    // .lt: padding 2px 20px 12px; h1 40px × 1.04; .meta margin-top 6 + 11px line
    final titleHeight = showLargeTitle
        ? 2 + scaler.scale(40) * 1.04 * (title.contains('\n') ? 2 : 1) + 12 + (meta != null ? 6 + scaler.scale(11) * 1.5 : 0)
        : 0.0;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _LargeTitleDelegate(
        title: title,
        meta: meta,
        leading: leading,
        actions: actions,
        bottom: bottom,
        top: top,
        titleHeight: titleHeight.toDouble(),
        colors: Halftone.of(context),
      ),
    );
  }
}

class _LargeTitleDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final Widget? meta;
  final Widget? leading;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;
  final double top;
  final double titleHeight;
  final HalftoneColors colors;

  _LargeTitleDelegate({
    required this.title,
    required this.meta,
    required this.leading,
    required this.actions,
    required this.bottom,
    required this.top,
    required this.titleHeight,
    required this.colors,
  });

  double get _bottomHeight => bottom?.preferredSize.height ?? 0;

  @override
  double get minExtent => top + kHalftoneBarHeight + _bottomHeight;

  @override
  double get maxExtent => minExtent + titleHeight;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final h = colors;
    final p = titleHeight == 0 ? 1.0 : halftoneCollapseProgress(shrinkOffset);
    final barH = top + kHalftoneBarHeight;
    final titleVisible = (titleHeight - shrinkOffset).clamp(0.0, titleHeight);

    final bar = ClipRect(
      child: BackdropFilter(
        // blur only once content can slide under the bar
        enabled: p > 0,
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: ColoredBox(
          color: h.bg.withValues(alpha: .9),
          child: Padding(
            padding: EdgeInsets.only(top: top, left: 8, right: 6),
            child: SizedBox(
              height: kHalftoneBarHeight,
              child: Row(children: [
                leading ?? const SizedBox(width: 44),
                // .bar .sm — the collapsed title
                Expanded(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: p,
                      child: Transform.translate(
                        offset: Offset(0, (1 - p) * 6),
                        child: Text(title.replaceAll('\n', ' '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: HalftoneType.title(h.ink, size: 15)),
                      ),
                    ),
                  ),
                ),
                if (actions.isEmpty) const SizedBox(width: 44),
                ...actions,
              ]),
            ),
          ),
        ),
      ),
    );

    return Stack(clipBehavior: Clip.hardEdge, children: [
      // .lt — large title, scrolls up under the bar
      if (titleHeight > 0)
        Positioned(
          left: 0,
          right: 0,
          top: barH,
          height: titleVisible,
          child: ClipRect(
            child: ColoredBox(
              color: h.bg,
              child: OverflowBox(
                alignment: Alignment.bottomLeft,
                minHeight: titleHeight,
                maxHeight: titleHeight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                  child: Opacity(
                    opacity: (1 - p * 1.1).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, -5 * p),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: HalftoneType.display(h.ink), semanticsLabel: title),
                          if (meta != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: DefaultTextStyle(
                                style: HalftoneType.label(h.mute, size: 11, tracking: .06, weight: FontWeight.w500),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                child: meta!,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      if (bottom != null)
        Positioned(left: 0, right: 0, bottom: 0, height: _bottomHeight, child: bottom!),
      Positioned(left: 0, right: 0, top: 0, height: barH, child: bar),
      // .bar::after — hairline that fades in with --p (tabs carry their own rule)
      if (bottom == null)
        Positioned(
          left: 0,
          right: 0,
          top: barH - 1,
          height: 1,
          child: Opacity(opacity: p, child: ColoredBox(color: h.line)),
        ),
    ]);
  }

  @override
  bool shouldRebuild(covariant _LargeTitleDelegate old) =>
      old.title != title ||
      old.meta != meta ||
      old.leading != leading ||
      old.actions != actions ||
      old.bottom != bottom ||
      old.top != top ||
      old.titleHeight != titleHeight ||
      old.colors != colors;
}

/// `.meta` line: uppercase mono, with an accent `<b>` segment.
class HalftoneMeta extends StatelessWidget {
  final String? accent;
  final String text;

  const HalftoneMeta({super.key, this.accent, required this.text});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Text.rich(TextSpan(children: [
      if (accent != null)
        TextSpan(text: '$accent ', style: TextStyle(color: h.accent, fontWeight: FontWeight.w600)),
      TextSpan(text: text.toUpperCase()),
    ]));
  }
}

// ---------------------------------------------------------------------------
// Sticky feed tabs
// ---------------------------------------------------------------------------

/// `.ftabs`: a 2px ink rule on top, a hairline below, 44px tabs, the selected
/// tab in accent with a 2px accent underline sliding between tabs (.45s ease).
class HalftoneTabs extends StatelessWidget implements PreferredSizeWidget {
  final TabController? controller;
  final List<Widget> tabs;
  final ValueChanged<int>? onTap;

  const HalftoneTabs({super.key, this.controller, required this.tabs, this.onTap});

  @override
  Size get preferredSize => const Size.fromHeight(kHalftoneTabsHeight);

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Container(
      decoration: BoxDecoration(
        color: h.bg,
        border: Border(top: BorderSide(color: h.ink, width: 2), bottom: BorderSide(color: h.line)),
      ),
      alignment: Alignment.bottomLeft,
      child: TabBar(
        controller: controller,
        tabs: tabs,
        onTap: onTap,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        dividerHeight: 0,
        indicatorWeight: 2,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom navigation
// ---------------------------------------------------------------------------

/// `.tabbar`: 92% plane, 16px backdrop blur, hairline on top, and the `.ind`
/// indicator (a 28×2 accent bar) springing between items over .5s.
class HalftoneNavBar extends StatelessWidget {
  final int selectedIndex;
  final int count;
  final Widget navigationBar;

  const HalftoneNavBar({super.key, required this.selectedIndex, required this.count, required this.navigationBar});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final reduce = Halftone.reduceMotion(context);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: h.bg.withValues(alpha: .92),
            border: Border(top: BorderSide(color: h.line)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Stack(clipBehavior: Clip.none, children: [
              navigationBar,
              if (count > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 2,
                  child: LayoutBuilder(builder: (context, c) {
                    final w = c.maxWidth / count;
                    return Stack(children: [
                      AnimatedPositioned(
                        duration: reduce ? Duration.zero : HalftoneDurations.navIndicator,
                        curve: kHalftoneSpring,
                        left: w * selectedIndex.clamp(0, count - 1),
                        width: w,
                        top: 0,
                        bottom: 0,
                        child: Center(child: SizedBox(width: 28, height: 2, child: ColoredBox(color: h.accent))),
                      ),
                    ]);
                  }),
                ),
              // Round 11: a dot trail runs from the old tab to the new one behind the indicator
              if (count > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 2,
                  height: 6,
                  child: IgnorePointer(child: HalftoneNavTrail(index: selectedIndex.clamp(0, count - 1), count: count)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The selected icon of the bottom bar. Round 9: lands when its tab is chosen, dipping to 88% (`:active .i`) and
/// springing back on the overshoot ease in .38s, in step with the red indicator sliding under it. Still when motion is
/// off.
class HalftoneNavIcon extends StatefulWidget {
  final Widget icon;

  const HalftoneNavIcon(this.icon, {super.key});

  @override
  State<HalftoneNavIcon> createState() => _HalftoneNavIconState();
}

class _HalftoneNavIconState extends State<HalftoneNavIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: HalftoneDurations.roll, value: 1);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!Halftone.reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.icon,
        builder: (context, child) {
          final t = _c.value;
          if (t >= 1) return child!;
          final scale = t < .25 ? 1 - .12 * (t / .25) : .88 + .12 * kHalftoneOvershoot.transform((t - .25) / .75);
          return Transform.scale(scale: scale, child: child);
        },
      );
}

// ---------------------------------------------------------------------------
// FAB
// ---------------------------------------------------------------------------

/// Tracks the list scroll like the prototype: hide when scrolling down past
/// 120px by more than 8px, show again on the way up.
class HalftoneScrollHide extends StatefulWidget {
  final Widget Function(BuildContext context, bool hidden) builder;
  final Widget child;

  const HalftoneScrollHide({super.key, required this.builder, required this.child});

  @override
  State<HalftoneScrollHide> createState() => _HalftoneScrollHideState();
}

class _HalftoneScrollHideState extends State<HalftoneScrollHide> {
  bool _hidden = false;
  double _last = 0;

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || n is! ScrollUpdateNotification) return false;
    final top = n.metrics.pixels;
    final dy = top - _last;
    if (dy.abs() > 8) {
      final hide = dy > 0 && top > 120;
      if (hide != _hidden) setState(() => _hidden = hide);
      _last = top;
    }
    return false;
  }

  /// Shows the FAB again, e.g. when the page changes.
  void reset() {
    if (_hidden) setState(() => _hidden = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
      widget.builder(context, _hidden),
    ]);
  }
}

/// `.fab`: 56px square accent plane; slides away (translateY(100px), opacity 0)
/// while the list scrolls down, comes back on scroll up; presses to .93.
class HalftoneFab extends StatelessWidget {
  final bool hidden;
  final VoidCallback onPressed;
  final Widget icon;
  final String tooltip;

  const HalftoneFab({super.key, this.hidden = false, required this.onPressed, required this.icon, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    final reduce = Halftone.reduceMotion(context);
    final h = Halftone.of(context);
    return IgnorePointer(
      ignoring: hidden,
      child: AnimatedSlide(
        offset: hidden ? const Offset(0, 100 / 56) : Offset.zero,
        duration: reduce ? Duration.zero : HalftoneDurations.fab,
        curve: kHalftoneEase,
        child: AnimatedOpacity(
          opacity: hidden ? 0 : 1,
          duration: reduce ? Duration.zero : HalftoneDurations.fadeIn,
          child: Tooltip(
            message: tooltip,
            child: HPressScale(
              scale: .93,
              onTap: onPressed,
              semanticLabel: tooltip,
              child: SizedBox(
                width: 56,
                height: 56,
                child: ColoredBox(
                  color: h.accent,
                  child: IconTheme(data: IconThemeData(color: h.accentInk, size: 24), child: Center(child: icon)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bits used by every page
// ---------------------------------------------------------------------------

/// `.sec` / `.lbl`: uppercase mono section label.
class HalftoneSection extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;
  final bool rule;
  final Widget? trailing;

  const HalftoneSection(this.text,
      {super.key, this.padding = const EdgeInsets.fromLTRB(16, 18, 16, 8), this.rule = false, this.trailing});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    Widget w = Padding(
      padding: padding,
      child: Row(children: [
        Expanded(
          child: Text(text.toUpperCase(),
              style: HalftoneType.label(h.mute), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        ?trailing,
      ]),
    );
    if (rule) {
      w = DecoratedBox(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: h.ink, width: 2))), child: w);
    }
    return Semantics(header: true, child: w);
  }
}

/// `.empty`: centered, a bold display line and a muted sentence.
class HalftoneEmpty extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? action;

  /// Round 9: the looping empty drawing above the title (three loops, then still).
  final bool art;

  /// Round 10: another drawing in place of the empty one (the magnifier of a search with no results).
  final Widget? artwork;

  const HalftoneEmpty({super.key, required this.title, this.message, this.action, this.art = true, this.artwork});

  /// A search that found nothing: the magnifier drawing over the title.
  factory HalftoneEmpty.search({Key? key, required String title, String? message}) =>
      HalftoneEmpty(key: key, title: title, message: message, artwork: const HalftoneSearchArt(width: 112));

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (art) ...[artwork ?? const HalftoneEmptyArt(width: 112), const SizedBox(height: 18)],
        Text(title,
            textAlign: TextAlign.center,
            style: HalftoneType.title(h.ink, size: 22, weight: FontWeight.w800, tracking: -.02)),
        if (message != null) ...[
          const SizedBox(height: 4),
          Text(message!, textAlign: TextAlign.center, style: HalftoneType.body(h.mute, size: 14, height: 1.5)),
        ],
        if (action != null) ...[const SizedBox(height: 18), action!],
      ]),
    );
  }
}

/// `.row2`: 28px leading, two-line text block, trailing chevron, hairline.
class HalftoneRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final int index;

  const HalftoneRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return HRise(
      index: index,
      step: HMotion.stagger,
      duration: HMotion.long,
      child: HalftonePress(
        enabled: onTap != null || onLongPress != null,
        scale: .985,
        child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          highlightColor: h.press,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: h.line))),
            child: Row(children: [
              if (leading != null) ...[
                SizedBox(width: 28, child: IconTheme(data: IconThemeData(color: h.accent, size: 20), child: leading!)),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: HalftoneType.title(h.ink, size: 15.5, tracking: -.01)),
                  if (subtitle != null)
                    Text(subtitle!,
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: HalftoneType.body(h.mute, size: 12, height: 1.4)),
                ]),
              ),
              const SizedBox(width: 12),
              trailing ?? HalftoneIcon(Icons.chevron_right, color: h.mute, size: 20),
            ]),
          ),
        ),
      ),
      ),
    );
  }
}

/// `.rk`: rank number in accent mono, e.g. "01".
class HalftoneRank extends StatelessWidget {
  final int rank;

  const HalftoneRank(this.rank, {super.key});

  @override
  Widget build(BuildContext context) => Text(rank.toString().padLeft(2, '0'),
      style: HalftoneType.mono(Halftone.of(context).accent, size: 13, weight: FontWeight.w600));
}

/// `.chip`: 28px hairline chip; `.on` is an ink plane.
class HalftoneChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;

  const HalftoneChip({super.key, required this.label, this.icon, this.selected = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final fg = selected ? h.bg : h.mute;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          // `.chip::after{inset:-8px -4px}` — a larger hit area than the drawn chip
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: AnimatedContainer(
            duration: HalftoneDurations.color,
            curve: kHalftoneEase,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: selected ? h.ink : Colors.transparent,
              border: Border.all(color: selected ? h.ink : h.line),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[HalftoneIcon(icon, size: 13, color: fg), const SizedBox(width: 6)],
              Text(label, style: HalftoneType.body(fg, size: 11.5, height: 1, weight: FontWeight.w500)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// `.seg`: 1.5px ink frame, an ink plate sliding under the selected option (.4s ease).
class HalftoneSegmented<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  const HalftoneSegmented({super.key, required this.options, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final index = options.indexWhere((o) => o.$1 == value).clamp(0, options.length - 1);
    final reduce = Halftone.reduceMotion(context);
    return Container(
      height: 47,
      decoration: BoxDecoration(border: Border.all(color: h.ink, width: 1.5)),
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth / options.length;
        return Stack(children: [
          AnimatedPositioned(
            duration: reduce ? Duration.zero : HalftoneDurations.tabUnderline,
            curve: kHalftoneEase,
            left: w * index,
            width: w,
            top: 0,
            bottom: 0,
            child: ColoredBox(color: h.ink),
          ),
          Row(children: [
            for (final (i, o) in options.indexed)
              Expanded(
                child: Semantics(
                  inMutuallyExclusiveGroup: true,
                  checked: i == index,
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(o.$1),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: reduce ? Duration.zero : HalftoneDurations.color,
                        style: HalftoneType.body(i == index ? h.bg : h.mute, size: 13, height: 1, weight: FontWeight.w600),
                        child: Text(o.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ]);
      }),
    );
  }
}

/// `.sh`: 56px sheet header with a hairline, title in display 800 17px.
class HalftoneSheetHeader extends StatelessWidget {
  final String title;
  final Widget? leading;
  final Widget? trailing;

  const HalftoneSheetHeader({super.key, required this.title, this.leading, this.trailing});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Container(
      height: 56,
      padding: EdgeInsets.only(left: leading == null ? 16 : 8, right: 8),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: h.line))),
      child: Row(children: [
        ?leading,
        Expanded(
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HalftoneType.title(h.ink, size: 17, weight: FontWeight.w800, tracking: -.01)),
        ),
        trailing ??
            IconButton(
              icon: const HalftoneIcon(Icons.close),
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => Navigator.maybePop(context),
            ),
      ]),
    );
  }
}

/// Opens a `.sheet`: square, flush to the bottom, slides up over .5s on the
/// Halftone ease behind the `.scrim`.
Future<T?> showHalftoneSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  bool isScrollControlled = true,
  bool useSafeArea = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    sheetAnimationStyle: HalftoneMotionStyles.sheet(context),
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    builder: (context) => SafeArea(
      top: false,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title != null) HalftoneSheetHeader(title: title),
        Flexible(child: builder(context)),
      ]),
    ),
  );
}

/// `.toast`: an ink plane above the tab bar with an optional underlined action.
void showHalftoneToast(BuildContext context, String message,
    {String? action, VoidCallback? onAction, HalftoneSnackKind? kind}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: kind == null ? Text(message) : HalftoneSnackContent(kind, message),
      duration: Duration(milliseconds: action != null ? 4200 : 2200),
      action: action == null ? null : SnackBarAction(label: action, onPressed: onAction ?? () {}),
    ));
}

/// Square, flat avatar plane (`.av`). Falls back to the initial on an ink plane.
class HalftoneInitialAvatar extends StatelessWidget {
  final String text;
  final double size;
  final bool accent;

  const HalftoneInitialAvatar({super.key, required this.text, this.size = 36, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final initial = text.isEmpty ? '?' : String.fromCharCodes(text.runes.take(1)).toUpperCase();
    return SizedBox(
      width: size,
      height: size,
      child: ColoredBox(
        color: accent ? h.accent : h.ink,
        child: Center(
          child: Text(initial,
              style: HalftoneType.title(accent ? h.accentInk : h.bg, size: size * .39, weight: FontWeight.w800)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pushed-page bar
// ---------------------------------------------------------------------------

/// `.back`: chevron + "Back" label, 44px tall.
class HalftoneBackButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const HalftoneBackButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final label = MaterialLocalizations.of(context).backButtonTooltip;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed ?? () => Navigator.maybePop(context),
        child: Container(
          height: 44,
          padding: const EdgeInsets.only(left: 6, right: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            HalftoneIcon(Icons.arrow_back_ios_new, size: 18, color: h.ink),
            const SizedBox(width: 4),
            Flexible(
              child: Text(_shortBack(context),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: HalftoneType.body(h.ink, size: 14, height: 1, weight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }

  static String _shortBack(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return switch (code) { 'zh' => '返回', 'ja' => '戻る', 'fr' => 'Retour', 'de' => 'Zurück', 'es' => 'Atrás', _ => 'Back' };
  }
}

/// `.bar` of a pushed page: back on the left, the title centred in display
/// 700 15px, a hairline below.
class HalftoneAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool showBack;

  const HalftoneAppBar({super.key, this.title, this.titleWidget, this.actions, this.bottom, this.showBack = true});

  @override
  Size get preferredSize => Size.fromHeight(kHalftoneBarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return AppBar(
      automaticallyImplyLeading: false,
      leadingWidth: showBack && canPop ? 96 : null,
      leading: showBack && canPop ? const Align(alignment: Alignment.centerLeft, child: HalftoneBackButton()) : null,
      centerTitle: true,
      title: titleWidget ??
          (title == null
              ? null
              : Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, style: HalftoneType.title(h.ink, size: 15))),
      actions: actions ?? (showBack && canPop ? const [SizedBox(width: 52)] : null),
      bottom: bottom,
    );
  }
}

/// `.banner`: the profile plane when the account has no header picture — an
/// ink field, an accent disc bleeding off the top right, a page-coloured block
/// on the left edge and a faint hairline across the middle.
class HalftoneBanner extends StatelessWidget {
  final double height;

  const HalftoneBanner({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final k = height / 132;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRect(
        child: ColoredBox(
          color: h.ink,
          child: Stack(children: [
            Positioned(
              left: 0,
              right: 0,
              top: height / 2,
              height: 1,
              child: ColoredBox(color: h.bg.withValues(alpha: .35)),
            ),
            Positioned(
              right: -34 * k,
              top: -30 * k,
              width: 150 * k,
              height: 150 * k,
              child: DecoratedBox(decoration: BoxDecoration(color: h.accent, shape: BoxShape.circle)),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Large-title page for screens whose body manages its own scroll view
// ---------------------------------------------------------------------------

/// A tab page with the `.bar` + `.lt` header above a body that scrolls on its
/// own (lists with their own controllers, tab views). The header listens to
/// the body's vertical scroll and collapses the large title into the bar with
/// the same `--p` progression as [HalftoneLargeTitleSliver].
class HalftoneLargeTitlePage extends StatefulWidget {
  final String title;
  final Widget? meta;
  final Widget? leading;
  final List<Widget> actions;

  /// Shown under the large title and kept when it collapses (a search field).
  final Widget? below;

  /// Sticky strip at the bottom of the header (tabs).
  final Widget? bottom;
  final Widget body;

  const HalftoneLargeTitlePage({
    super.key,
    required this.title,
    this.meta,
    this.leading,
    this.actions = const [],
    this.below,
    this.bottom,
    required this.body,
  });

  @override
  State<HalftoneLargeTitlePage> createState() => _HalftoneLargeTitlePageState();
}

class _HalftoneLargeTitlePageState extends State<HalftoneLargeTitlePage> {
  final ValueNotifier<double> _offset = ValueNotifier(0);

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical && (n is ScrollUpdateNotification || n is ScrollEndNotification)) {
      _offset.value = n.metrics.pixels.clamp(0, 400).toDouble();
    }
    return false;
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final scaler = MediaQuery.textScalerOf(context);
    final titleHeight = 2 + scaler.scale(40) * 1.04 + 12 + (widget.meta != null ? 6 + scaler.scale(11) * 1.5 : 0);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ValueListenableBuilder<double>(
        valueListenable: _offset,
        builder: (context, offset, _) {
          final p = halftoneCollapseProgress(offset);
          final visible = (titleHeight - offset).clamp(0.0, titleHeight);
          return ColoredBox(
            color: h.bg,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              SizedBox(height: top),
              SizedBox(
                height: kHalftoneBarHeight,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8, right: 6),
                  child: Row(children: [
                    widget.leading ?? const SizedBox(width: 44),
                    Expanded(
                      child: Opacity(
                        opacity: p,
                        child: Transform.translate(
                          offset: Offset(0, (1 - p) * 6),
                          child: Text(widget.title,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: HalftoneType.title(h.ink, size: 15)),
                        ),
                      ),
                    ),
                    if (widget.actions.isEmpty) const SizedBox(width: 44),
                    ...widget.actions,
                  ]),
                ),
              ),
              ClipRect(
                child: SizedBox(
                  height: visible,
                  child: OverflowBox(
                    alignment: Alignment.bottomLeft,
                    minHeight: titleHeight,
                    maxHeight: titleHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                      child: Opacity(
                        opacity: (1 - p * 1.1).clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, -5 * p),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: HalftoneType.display(h.ink)),
                            if (widget.meta != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: DefaultTextStyle(
                                  style: HalftoneType.label(h.mute, size: 11, tracking: .06, weight: FontWeight.w500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  child: widget.meta!,
                                ),
                              ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ?widget.below,
              if (widget.bottom == null)
                Opacity(opacity: p, child: Container(height: 1, color: h.line))
              else
                widget.bottom!,
            ]),
          );
        },
      ),
      Expanded(child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.body)),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Text tabs for dynamic lists (folders, filters)
// ---------------------------------------------------------------------------

/// `.ftabs` for a list of options that is not a [TabController] (saved folders):
/// 44px labels, the selected one bold in accent, a 2px accent underline that
/// slides (.45s ease) to the selected label, 10px inset on each side.
class HalftoneTextTabs<T> extends StatefulWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final void Function(T value, String label)? onLongPress;
  final bool rule;

  const HalftoneTextTabs(
      {super.key, required this.options, required this.value, required this.onChanged, this.onLongPress, this.rule = true});

  @override
  State<HalftoneTextTabs<T>> createState() => _HalftoneTextTabsState<T>();
}

class _HalftoneTextTabsState<T> extends State<HalftoneTextTabs<T>> {
  final Map<int, GlobalKey> _keys = {};
  final GlobalKey _rowKey = GlobalKey();
  Rect? _underline;

  void _measure() {
    final index = widget.options.indexWhere((o) => o.$1 == widget.value);
    final row = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    final tab = _keys[index]?.currentContext?.findRenderObject() as RenderBox?;
    if (row == null || tab == null || !row.hasSize || !tab.hasSize) {
      if (_underline != null) setState(() => _underline = null);
      return;
    }
    final offset = tab.localToGlobal(Offset.zero, ancestor: row);
    final rect = Rect.fromLTWH(offset.dx + 10, 0, tab.size.width - 20, 2);
    if (rect != _underline) setState(() => _underline = rect);
  }

  @override
  void didUpdateWidget(covariant HalftoneTextTabs<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final reduce = Halftone.reduceMotion(context);
    final u = _underline;
    // Spans the full width so the rules run edge to edge and the tabs start on the left axis
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: h.bg,
        border: Border(
          top: widget.rule ? BorderSide(color: h.ink, width: 2) : BorderSide.none,
          bottom: BorderSide(color: h.line),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Stack(key: _rowKey, children: [
          Row(children: [
            for (final (i, o) in widget.options.indexed)
              Semantics(
                selected: o.$1 == widget.value,
                button: true,
                child: GestureDetector(
                  key: _keys.putIfAbsent(i, GlobalKey.new),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onChanged(o.$1),
                  onLongPress: widget.onLongPress == null ? null : () => widget.onLongPress!(o.$1, o.$2),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    child: AnimatedDefaultTextStyle(
                      duration: reduce ? Duration.zero : HalftoneDurations.color,
                      style: HalftoneType.body(o.$1 == widget.value ? h.accent : h.mute,
                          size: 14, height: 1, weight: o.$1 == widget.value ? FontWeight.w700 : FontWeight.w500),
                      child: Text(o.$2),
                    ),
                  ),
                ),
              ),
          ]),
          if (u != null)
            AnimatedPositioned(
              duration: reduce ? Duration.zero : HalftoneDurations.tabUnderline,
              curve: kHalftoneEase,
              left: u.left,
              width: u.width,
              bottom: 0,
              height: 2,
              child: ColoredBox(color: h.accent),
            ),
          // Round 11: three dots drop onto the new underline
          if (u != null)
            AnimatedPositioned(
              duration: reduce ? Duration.zero : HalftoneDurations.tabUnderline,
              curve: kHalftoneEase,
              left: u.left,
              width: u.width,
              bottom: 2,
              height: 14,
              child: IgnorePointer(child: ExcludeSemantics(child: HalftoneTabLanding(value: widget.value, width: u.width))),
            ),
        ]),
      ),
    );
  }
}
