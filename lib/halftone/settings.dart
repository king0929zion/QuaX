// Halftone settings: numbered mono groups, rows on a hard left axis (glyph
// column at 16px, text at 56px), hairlines inset to the text axis, and square
// red controls (switch, radio, slider) that drive the pref package's service.
import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/motion_art_r11.dart';
import 'package:quax/halftone/widgets.dart';

/// Left edge of the text column of every settings row.
const double kHalftoneSettingsTextAxis = 56;

/// Labels of the settings groups that the app's translations do not carry.
enum HalftoneSettingsLabel { reading, appearance, account, data, about, display, behaviour, playback, video }

String halftoneSettingsLabel(BuildContext context, HalftoneSettingsLabel label) {
  final code = Localizations.localeOf(context).languageCode;
  const zh = {
    HalftoneSettingsLabel.reading: '阅读',
    HalftoneSettingsLabel.appearance: '外观',
    HalftoneSettingsLabel.account: '账户',
    HalftoneSettingsLabel.data: '数据',
    HalftoneSettingsLabel.about: '关于',
    HalftoneSettingsLabel.display: '显示',
    HalftoneSettingsLabel.behaviour: '行为',
    HalftoneSettingsLabel.playback: '播放',
    HalftoneSettingsLabel.video: '视频',
  };
  const ja = {
    HalftoneSettingsLabel.reading: '閲覧',
    HalftoneSettingsLabel.appearance: '外観',
    HalftoneSettingsLabel.account: 'アカウント',
    HalftoneSettingsLabel.data: 'データ',
    HalftoneSettingsLabel.about: '情報',
    HalftoneSettingsLabel.display: '表示',
    HalftoneSettingsLabel.behaviour: '動作',
    HalftoneSettingsLabel.playback: '再生',
    HalftoneSettingsLabel.video: '動画',
  };
  const en = {
    HalftoneSettingsLabel.reading: 'Reading',
    HalftoneSettingsLabel.appearance: 'Appearance',
    HalftoneSettingsLabel.account: 'Account',
    HalftoneSettingsLabel.data: 'Data',
    HalftoneSettingsLabel.about: 'About',
    HalftoneSettingsLabel.display: 'Display',
    HalftoneSettingsLabel.behaviour: 'Behaviour',
    HalftoneSettingsLabel.playback: 'Playback',
    HalftoneSettingsLabel.video: 'Video',
  };
  return (switch (code) { 'zh' => zh, 'ja' => ja, _ => en })[label]!;
}

/// A numbered group: `01  READING` in small uppercase IBM Plex Mono — the
/// number in the glyph column, the title on the text axis — then its rows,
/// separated by hairlines inset to the text axis.
class HalftoneSettingsGroup extends StatelessWidget {
  final int number;
  final String title;
  final List<Widget> children;

  /// Draws the ink rule above the group. Off for the group right under a rule.
  final bool rule;

  const HalftoneSettingsGroup({
    super.key,
    required this.number,
    required this.title,
    required this.children,
    this.rule = true,
  });

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Semantics(
        header: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
          decoration: rule ? BoxDecoration(border: Border(top: BorderSide(color: h.ink, width: 1.5))) : null,
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            SizedBox(
              width: kHalftoneSettingsTextAxis - 16,
              child: Text(number.toString().padLeft(2, '0'),
                  style: HalftoneType.mono(h.accent, size: 11, weight: FontWeight.w600, tracking: .08)),
            ),
            Expanded(
              child: Text(title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HalftoneType.label(h.mute, size: 11, tracking: .16)),
            ),
          ]),
        ),
      ),
      for (final (i, child) in children.indexed) ...[
        if (i > 0) const HalftoneSettingsDivider(),
        child,
      ],
      const SizedBox(height: 6),
    ]);
  }
}

/// The hairline between two settings rows, from the text axis to the edge.
class HalftoneSettingsDivider extends StatelessWidget {
  const HalftoneSettingsDivider({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: kHalftoneSettingsTextAxis),
        child: SizedBox(height: 1, child: ColoredBox(color: Halftone.of(context).line)),
      );
}

/// A settings row: a Lucide glyph in a 24px column, the title over a muted
/// subtitle on the text axis, then a value in mono and/or a trailing control.
/// [destructive] rows draw their glyph and title in the accent red.
class HalftoneSettingsTile extends StatelessWidget {
  final HalftoneGlyph? glyph;
  final Widget title;
  final Widget? subtitle;
  final Widget? value;
  final Widget? trailing;
  final bool chevron;
  final bool destructive;
  final bool enabled;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final int subtitleLines;

  /// Defaults to 16px left, 14px right; a row without a [glyph] has no glyph column.
  final EdgeInsetsGeometry? padding;

  const HalftoneSettingsTile({
    super.key,
    this.glyph,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.chevron = false,
    this.destructive = false,
    this.enabled = true,
    this.onTap,
    this.onLongPress,
    this.subtitleLines = 2,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final strong = destructive ? h.accent : h.ink;
    Widget row = Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: padding ?? const EdgeInsets.fromLTRB(16, 13, 14, 13),
      child: Row(children: [
        if (glyph != null)
          SizedBox(
            width: kHalftoneSettingsTextAxis - 16,
            child: Align(alignment: Alignment.centerLeft, child: HIcon(glyph!, size: 22, color: strong)),
          ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            DefaultTextStyle(
              style: HalftoneType.title(strong, size: 15.5, tracking: -.01).copyWith(height: 1.3),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              child: title,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 3),
              DefaultTextStyle(
                style: HalftoneType.body(h.mute, size: 12.5, height: 1.4),
                maxLines: subtitleLines,
                overflow: TextOverflow.ellipsis,
                child: subtitle!,
              ),
            ],
          ]),
        ),
        if (value != null) ...[
          const SizedBox(width: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 132),
            child: DefaultTextStyle(
              style: HalftoneType.mono(h.ink, size: 12.5, weight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              child: value!,
            ),
          ),
        ],
        if (trailing != null) ...[const SizedBox(width: 14), trailing!],
        if (chevron) ...[
          SizedBox(width: value == null ? 12 : 4),
          HIcon(HIcons.chevron, size: 18, color: h.mute),
        ],
      ]),
    );
    if (!enabled) row = Opacity(opacity: .4, child: row);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        onLongPress: enabled ? onLongPress : null,
        highlightColor: h.press,
        splashColor: Colors.transparent,
        child: row,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Square controls
// ---------------------------------------------------------------------------

/// A square switch: an ink-outlined track with an ink block when off, a red
/// track with a page-coloured block when on.
class HalftoneSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const HalftoneSwitch({super.key, required this.value, this.onChanged});

  static const double width = 44;
  static const double height = 24;

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final duration = Halftone.reduceMotion(context) ? Duration.zero : HalftoneDurations.press;
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        // A 48×48 touch target around the 44×24 switch
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
          child: Stack(clipBehavior: Clip.none, children: [
           AnimatedContainer(
            duration: duration,
            curve: kHalftoneEase,
            width: width,
            height: height,
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              color: value ? h.accent : Colors.transparent,
              border: Border.all(color: value ? h.accent : h.ink, width: 1.5),
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: kHalftoneEase,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: duration,
                width: 14,
                height: 14,
                color: value ? h.accentInk : h.ink,
              ),
            ),
           ),
            // Round 11: dots spray out of the knob when it turns on, gather back when it turns off
            Positioned.fill(child: IgnorePointer(child: HSwitchSpark(value: value))),
          ]),
        ),
      ),
    );
  }
}

/// A square radio mark: an ink square, filled with a red block when chosen.
class HalftoneRadioMark extends StatelessWidget {
  final bool selected;

  const HalftoneRadioMark({super.key, required this.selected});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final duration = Halftone.reduceMotion(context) ? Duration.zero : HalftoneDurations.press;
    return Stack(clipBehavior: Clip.none, children: [
      AnimatedContainer(
        duration: duration,
        width: 20,
        height: 20,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(border: Border.all(color: selected ? h.accent : h.ink, width: 1.5)),
        child: AnimatedContainer(duration: duration, color: selected ? h.accent : Colors.transparent),
      ),
      // Round 11: a square ring of dots opens round the mark when it is chosen
      Positioned.fill(child: IgnorePointer(child: HRadioPulse(selected: selected))),
    ]);
  }
}

/// Square slider thumb in the accent red.
class HalftoneSliderThumb extends SliderComponentShape {
  final double size;

  const HalftoneSliderThumb({this.size = 16});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.square(size);

  @override
  void paint(PaintingContext context, Offset center,
      {required Animation<double> activationAnimation,
      required Animation<double> enableAnimation,
      required bool isDiscrete,
      required TextPainter labelPainter,
      required RenderBox parentBox,
      required SliderThemeData sliderTheme,
      required TextDirection textDirection,
      required double value,
      required double textScaleFactor,
      required Size sizeWithOverflow}) {
    final s = size + 2 * activationAnimation.value;
    context.canvas.drawRect(Rect.fromCenter(center: center, width: s, height: s),
        Paint()..color = sliderTheme.thumbColor ?? const Color(0xFFE5321B));
  }
}

/// Square tick marks on the slider track.
class HalftoneSliderTick extends SliderTickMarkShape {
  const HalftoneSliderTick();

  @override
  Size getPreferredSize({required SliderThemeData sliderTheme, required bool isEnabled}) => const Size.square(3);

  @override
  void paint(PaintingContext context, Offset center,
      {required RenderBox parentBox,
      required SliderThemeData sliderTheme,
      required Animation<double> enableAnimation,
      required Offset thumbCenter,
      required bool isEnabled,
      required TextDirection textDirection}) {
    final active = textDirection == TextDirection.ltr ? center.dx <= thumbCenter.dx : center.dx >= thumbCenter.dx;
    final color = active ? sliderTheme.activeTickMarkColor : sliderTheme.inactiveTickMarkColor;
    context.canvas.drawRect(Rect.fromCenter(center: center, width: 3, height: 3), Paint()..color = color ?? Colors.grey);
  }
}

// ---------------------------------------------------------------------------
// Pref-bound rows
// ---------------------------------------------------------------------------

/// A [PrefSwitch] drawn as a [HalftoneSettingsTile] with a [HalftoneSwitch].
/// Its state keeps the pref package's key listener; a pref with no value yet
/// falls back to the package's own row, as [PrefSwitch] does.
class HalftonePrefSwitch extends PrefSwitch {
  final HalftoneGlyph? glyph;

  const HalftonePrefSwitch({
    super.key,
    super.title,
    required super.pref,
    super.subtitle,
    super.ignoreTileTap,
    super.onChange,
    super.disabled,
    super.reversed,
    this.glyph,
    this.padding,
  });

  final EdgeInsetsGeometry? padding;

  @override
  PrefSwitchState createState() => _HalftonePrefSwitchState();
}

class _HalftonePrefSwitchState extends PrefSwitchState {
  HalftonePrefSwitch get _widget => widget as HalftonePrefSwitch;

  void _set(bool value) {
    HalftoneHaptics.selection();
    PrefService.of(context, listen: false).set(widget.pref, widget.reversed ? !value : value);
    widget.onChange?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.disabled ?? PrefDisableState.of(context)?.disabled ?? false;
    bool? stored;
    try {
      stored = PrefService.of(context).get<bool>(widget.pref);
    } catch (_) {
      stored = null;
    }
    if (stored == null) return super.build(context);
    final value = widget.reversed ? !stored : stored;

    return HalftoneSettingsTile(
      glyph: _widget.glyph,
      padding: _widget.padding,
      title: widget.title ?? const SizedBox.shrink(),
      subtitle: widget.subtitle,
      enabled: !disabled,
      trailing: HalftoneSwitch(value: value, onChanged: disabled ? null : _set),
      onTap: widget.ignoreTileTap ? null : () => _set(!value),
    );
  }
}

/// Listens to one pref key, like the pref package's own rows.
mixin _PrefKeyListener<W extends StatefulWidget> on State<W> {
  String get prefKey;

  void _onNotify() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    PrefService.of(context).addKeyListener(prefKey, _onNotify);
    super.didChangeDependencies();
  }

  @override
  void deactivate() {
    PrefService.of(context).removeKeyListener(prefKey, _onNotify);
    super.deactivate();
  }
}

/// One choice of a [HalftonePrefChoice].
class HalftoneChoice<T> {
  final T value;
  final String label;

  const HalftoneChoice(this.value, this.label);
}

/// A pref with a few values: the row shows the current one in mono on the
/// right; tapping it opens a sheet of square red radios.
class HalftonePrefChoice<T> extends StatefulWidget {
  final String pref;
  final String title;
  final String? subtitle;
  final HalftoneGlyph? glyph;
  final List<HalftoneChoice<T>> choices;
  final ValueChanged<T>? onChange;
  final bool disabled;

  const HalftonePrefChoice({
    super.key,
    required this.pref,
    required this.title,
    required this.choices,
    this.subtitle,
    this.glyph,
    this.onChange,
    this.disabled = false,
  });

  @override
  State<HalftonePrefChoice<T>> createState() => _HalftonePrefChoiceState<T>();
}

class _HalftonePrefChoiceState<T> extends State<HalftonePrefChoice<T>> with _PrefKeyListener {
  @override
  String get prefKey => widget.pref;

  T? _current(BasePrefService prefs) {
    try {
      final value = prefs.get<T>(widget.pref);
      return widget.choices.any((c) => c.value == value) ? value : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _choose(BuildContext context) async {
    final prefs = PrefService.of(context, listen: false);
    final current = _current(prefs);
    final chosen = await showHalftoneSheet<HalftoneChoice<T>>(
      context: context,
      title: widget.title,
      builder: (context) => HalftoneChoiceList<T>(
        choices: widget.choices,
        selected: current,
        onSelected: (choice) => Navigator.pop(context, choice),
      ),
    );
    if (chosen == null || chosen.value == current) return;
    await prefs.set(widget.pref, chosen.value);
    widget.onChange?.call(chosen.value);
  }

  @override
  Widget build(BuildContext context) {
    final current = _current(PrefService.of(context));
    final label = widget.choices.where((c) => c.value == current).map((c) => c.label).firstOrNull;
    return HalftoneSettingsTile(
      glyph: widget.glyph,
      title: Text(widget.title),
      subtitle: widget.subtitle == null ? null : Text(widget.subtitle!),
      value: label == null ? null : Text(label),
      chevron: true,
      enabled: !widget.disabled,
      onTap: () => _choose(context),
    );
  }
}

/// The rows of a choice sheet: a square radio on the glyph column, the label on the text axis.
class HalftoneChoiceList<T> extends StatelessWidget {
  final List<HalftoneChoice<T>> choices;
  final T? selected;
  final ValueChanged<HalftoneChoice<T>> onSelected;

  const HalftoneChoiceList({super.key, required this.choices, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final index = choices.indexWhere((c) => c.value == selected);
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 8),
      controller: index > 6 ? ScrollController(initialScrollOffset: (index - 3) * 53.0) : null,
      itemCount: choices.length,
      separatorBuilder: (_, _) => const HalftoneSettingsDivider(),
      itemBuilder: (context, i) {
        final choice = choices[i];
        final on = choice.value == selected;
        return Semantics(
          inMutuallyExclusiveGroup: true,
          checked: on,
          child: InkWell(
            onTap: () {
              HalftoneHaptics.selection();
              onSelected(choice);
            },
            highlightColor: h.press,
            splashColor: Colors.transparent,
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                SizedBox(
                    width: kHalftoneSettingsTextAxis - 16,
                    child: Align(alignment: Alignment.centerLeft, child: HalftoneRadioMark(selected: on))),
                Expanded(
                  child: Text(choice.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HalftoneType.body(h.ink, size: 15, height: 1.2, weight: on ? FontWeight.w700 : FontWeight.w400)),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

/// A numeric pref: the row with its value in mono, a square red slider on the
/// text axis below it.
class HalftonePrefSlider extends StatefulWidget {
  final String pref;
  final String title;
  final String? subtitle;
  final HalftoneGlyph? glyph;
  final double min;
  final double max;
  final int? divisions;
  final String Function(double value) format;

  const HalftonePrefSlider({
    super.key,
    required this.pref,
    required this.title,
    required this.min,
    required this.max,
    required this.format,
    this.subtitle,
    this.glyph,
    this.divisions,
  });

  @override
  State<HalftonePrefSlider> createState() => _HalftonePrefSliderState();
}

class _HalftonePrefSliderState extends State<HalftonePrefSlider> with _PrefKeyListener {
  @override
  String get prefKey => widget.pref;

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final prefs = PrefService.of(context);
    double value;
    try {
      value = (prefs.get<num>(widget.pref) ?? widget.min).toDouble();
    } catch (_) {
      value = widget.min;
    }
    value = value.clamp(widget.min, widget.max);

    return MergeSemantics(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        HalftoneSettingsTile(
          glyph: widget.glyph,
          title: Text(widget.title),
          subtitle: widget.subtitle == null ? null : Text(widget.subtitle!),
          value: Text(widget.format(value), style: HalftoneType.mono(h.accent, size: 13, weight: FontWeight.w600)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kHalftoneSettingsTextAxis - 8, 0, 6, 10),
          child: Slider(
            value: value,
            min: widget.min,
            max: widget.max,
            divisions: widget.divisions,
            semanticFormatterCallback: widget.format,
            onChanged: (v) => prefs.set(widget.pref, v),
          ),
        ),
      ]),
    );
  }
}

/// Rebuilds [builder] whenever the pref [pref] changes, for values shown on
/// another page than the one that changes them.
class HalftonePrefValue<T> extends StatefulWidget {
  final String pref;
  final Widget Function(BuildContext context, T? value) builder;

  const HalftonePrefValue({super.key, required this.pref, required this.builder});

  @override
  State<HalftonePrefValue<T>> createState() => _HalftonePrefValueState<T>();
}

class _HalftonePrefValueState<T> extends State<HalftonePrefValue<T>> with _PrefKeyListener {
  @override
  String get prefKey => widget.pref;

  @override
  Widget build(BuildContext context) {
    T? value;
    try {
      value = PrefService.of(context).get<T>(widget.pref);
    } catch (_) {
      value = null;
    }
    return widget.builder(context, value);
  }
}
