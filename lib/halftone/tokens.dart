// Halftone design tokens.
//
// Layout language: Swiss poster grid. One hard left axis, flat planes,
// hairline rules, a single red accent. Zero radius, zero elevation.
// Values are taken 1:1 from the Halftone prototype (Halftone.html, :root).
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Font families bundled as assets (SIL OFL 1.1).
const kHalftoneDisplay = 'Archivo';
const kHalftoneMono = 'IBMPlexMono';

/// CJK and math fall back to the system fonts, as `--f-body` does in the prototype
/// ('Noto Sans SC', 'PingFang SC', system-ui).
const kHalftoneFallback = <String>[
  'Noto Sans SC',
  'Noto Sans CJK SC',
  'PingFang SC',
  'Source Han Sans SC',
  'Noto Color Emoji',
  'Noto Emoji',
  'sans-serif',
  'NotoSansMathAccents',
];

/// `--ease: cubic-bezier(.2,.8,.2,1)`
const Curve kHalftoneEase = Cubic(.2, .8, .2, 1);

/// Round 10: the widest a column of posts gets on a tablet or in landscape; it is centered beyond that.
const double kHalftoneReadableWidth = 680;

/// `.ind` spring: `cubic-bezier(.3,1.25,.4,1)`
const Curve kHalftoneSpring = Cubic(.3, 1.25, .4, 1);

/// `pop`/`.ck`: `cubic-bezier(.3,1.6,.5,1)`
const Curve kHalftoneOvershoot = Cubic(.3, 1.6, .5, 1);

/// Motion durations from the prototype CSS.
abstract final class HalftoneDurations {
  static const fadeIn = Duration(milliseconds: 300);
  static const rise = Duration(milliseconds: 550);
  static const riseStep = Duration(milliseconds: 55);
  static const shim = Duration(milliseconds: 1100);
  static const pop = Duration(milliseconds: 500);
  static const burst = Duration(milliseconds: 500);
  static const roll = Duration(milliseconds: 380);
  static const flash = Duration(milliseconds: 1600);
  static const page = Duration(milliseconds: 450);
  static const under = Duration(milliseconds: 500);
  static const tabUnderline = Duration(milliseconds: 450);
  static const navIndicator = Duration(milliseconds: 500);
  static const sheet = Duration(milliseconds: 500);
  static const scrim = Duration(milliseconds: 400);
  static const toast = Duration(milliseconds: 400);
  static const color = Duration(milliseconds: 250);
  static const press = Duration(milliseconds: 250);
  static const fab = Duration(milliseconds: 400);

  // Round 9: one short scale for everything that is not a prototype keyframe, so the app moves at one tempo.
  // Restrained and crisp: feedback in 150ms, small swaps in 200ms, size changes in 250ms, never over 500ms.
  /// Press feedback, small fades.
  static const quick = Duration(milliseconds: 150);

  /// Swapping one small thing for another (icons, labels, loading → content).
  static const snap = Duration(milliseconds: 200);

  /// A block growing or shrinking (expanding text, error details).
  static const expand = Duration(milliseconds: 250);

  /// Dialogs and menus open fast and leave faster.
  static const dialogIn = Duration(milliseconds: 220);
  static const dialogOut = Duration(milliseconds: 160);

  /// Sheets leave faster than they come.
  static const sheetOut = Duration(milliseconds: 320);

  /// Pull to refresh: the dots settle back after a refresh.
  static const refreshSettle = Duration(milliseconds: 300);

  /// One loop of an illustration (empty, offline). Loops a few times, then rests.
  static const doodleLoop = Duration(milliseconds: 2400);
}

/// The Halftone palette, exposed as a [ThemeExtension] so every widget can read
/// the exact tokens (`Halftone.of(context).ink`).
@immutable
class HalftoneColors extends ThemeExtension<HalftoneColors> {
  final Color bg;
  final Color ink;
  final Color mute;
  final Color line;
  final Color soft;
  final Color press;
  final Color accent;
  final Color accentInk;
  final Color scrim;

  const HalftoneColors({
    required this.bg,
    required this.ink,
    required this.mute,
    required this.line,
    required this.soft,
    required this.press,
    required this.accent,
    required this.accentInk,
    required this.scrim,
  });

  static const light = HalftoneColors(
    bg: Color(0xFFFFFFFF),
    ink: Color(0xFF111110),
    mute: Color(0xFF6B6866),
    line: Color(0xFFE4E2DF),
    soft: Color(0xFFF3F2F0),
    press: Color(0xFFF7F6F4),
    accent: Color(0xFFD8261E),
    accentInk: Color(0xFFFFFFFF),
    scrim: Color(0x6B111110), // rgba(17,17,16,.42)
  );

  static const dark = HalftoneColors(
    bg: Color(0xFF0F0F0E),
    ink: Color(0xFFF3F1EE),
    mute: Color(0xFFA29E9A),
    line: Color(0xFF625F5B), // round 10: 3.0:1 on the page (was 2A2927, 1.3:1), still 1px
    soft: Color(0xFF1A1918),
    press: Color(0xFF151514),
    accent: Color(0xFFFF5247),
    accentInk: Color(0xFF0F0F0E),
    scrim: Color(0x99000000), // rgba(0,0,0,.6)
  );

  /// The "true black" preference of QuaX, kept: the planes go to pure black.
  static final trueBlack = dark.copyWith(bg: const Color(0xFF000000), press: const Color(0xFF0A0A0A), soft: const Color(0xFF141413));

  bool get isDark => bg.computeLuminance() < .5;

  @override
  HalftoneColors copyWith({
    Color? bg,
    Color? ink,
    Color? mute,
    Color? line,
    Color? soft,
    Color? press,
    Color? accent,
    Color? accentInk,
    Color? scrim,
  }) =>
      HalftoneColors(
        bg: bg ?? this.bg,
        ink: ink ?? this.ink,
        mute: mute ?? this.mute,
        line: line ?? this.line,
        soft: soft ?? this.soft,
        press: press ?? this.press,
        accent: accent ?? this.accent,
        accentInk: accentInk ?? this.accentInk,
        scrim: scrim ?? this.scrim,
      );

  @override
  HalftoneColors lerp(ThemeExtension<HalftoneColors>? other, double t) {
    if (other is! HalftoneColors) return this;
    return HalftoneColors(
      bg: Color.lerp(bg, other.bg, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mute: Color.lerp(mute, other.mute, t)!,
      line: Color.lerp(line, other.line, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      press: Color.lerp(press, other.press, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

/// Colour of tappable entities (#tags, @mentions, links) in tweet text. The
/// entity spans are built without a context, so the app shell keeps this in
/// step with the current theme (`.tx .tag{color:var(--accent)}`).
/// Short accessor: `Halftone.of(context)`.
abstract final class Halftone {
  static HalftoneColors of(BuildContext context) =>
      Theme.of(context).extension<HalftoneColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? HalftoneColors.dark : HalftoneColors.light);

  /// Whether motion should be skipped (system "remove animations" or the QuaX preference).
  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true || HalftoneMotion.maybeOf(context)?.disabled == true;

  /// [d], or no time at all when motion is off.
  static Duration duration(BuildContext context, Duration d) => reduceMotion(context) ? Duration.zero : d;
}

/// Carries the QuaX "disable animations" preference down the tree.
class HalftoneMotion extends InheritedWidget {
  final bool disabled;

  const HalftoneMotion({super.key, required this.disabled, required super.child});

  static HalftoneMotion? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<HalftoneMotion>();

  @override
  bool updateShouldNotify(HalftoneMotion oldWidget) => oldWidget.disabled != disabled;
}

/// Type styles from the prototype. Sizes are the CSS px values.
abstract final class HalftoneType {
  static TextStyle display(Color c, {double size = 40}) => TextStyle(
        fontFamily: kHalftoneDisplay,
        fontFamilyFallback: kHalftoneFallback,
        fontWeight: FontWeight.w800,
        fontSize: size,
        height: 1.04,
        letterSpacing: -.035 * size,
        color: c,
      );

  static TextStyle title(Color c, {double size = 15, FontWeight weight = FontWeight.w700, double tracking = 0}) => TextStyle(
        fontFamily: kHalftoneDisplay,
        fontFamilyFallback: kHalftoneFallback,
        fontWeight: weight,
        fontSize: size,
        letterSpacing: tracking * size,
        color: c,
      );

  static TextStyle body(Color c, {double size = 15, double height = 1.55, FontWeight weight = FontWeight.w400}) => TextStyle(
        fontFamily: kHalftoneDisplay,
        fontFamilyFallback: kHalftoneFallback,
        fontWeight: weight,
        fontSize: size,
        height: height,
        color: c,
      );

  /// `.mono` with tabular numerals.
  static TextStyle mono(Color c, {double size = 11.5, FontWeight weight = FontWeight.w400, double tracking = 0}) => TextStyle(
        fontFamily: kHalftoneMono,
        fontFamilyFallback: kHalftoneFallback,
        fontWeight: weight,
        fontSize: size,
        letterSpacing: tracking * size,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: c,
      );

  /// `.meta`, `.sec`, `.lbl`, `.xlab`: uppercase mono labels.
  static TextStyle label(Color c, {double size = 10.5, double tracking = .1, FontWeight weight = FontWeight.w600}) =>
      mono(c, size: size, weight: weight, tracking: tracking);
}

void registerHalftoneFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Archivo'], await rootBundle.loadString('assets/fonts/halftone/OFL-Archivo.txt'));
    yield LicenseEntryWithLineBreaks(
        ['IBM Plex Mono'], await rootBundle.loadString('assets/fonts/halftone/OFL-IBMPlexMono.txt'));
  });
}
