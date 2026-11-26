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

/// Round 12: the motion tokens. Every Halftone animation takes its time and its curve from here, so the whole app moves
/// at one tempo: four durations for things that happen once, two for things that loop, and five curves.
abstract final class HMotion {
  /// Press feedback, colour, a small fade or swap. Felt rather than watched.
  static const short = Duration(milliseconds: 160);

  /// A block changing size, a dialog or a menu opening, a tab indicator moving.
  static const medium = Duration(milliseconds: 300);

  /// Pages, sheets, and the small drawings tied to something the user just did (a switch, a toast, a check).
  static const long = Duration(milliseconds: 520);

  /// A drawing that draws itself once (an empty state, a frame, an avatar printed in).
  static const extraLong = Duration(milliseconds: 900);

  /// One cycle of a loader, or of a drawing that loops a few times.
  static const loop = Duration(milliseconds: 1200);

  /// One loop of a slow, ambient illustration.
  static const ambient = Duration(milliseconds: 2400);

  /// The step between items that come in one after another.
  static const stagger = Duration(milliseconds: 50);

  /// How long a passing confirmation ("Refreshed", a flash) stays before it leaves. Not a motion, a pause.
  static const hold = Duration(milliseconds: 1400);

  /// How long a toast stays.
  static const toastHold = Duration(seconds: 4);

  /// The durations an animation may take.
  static const durations = <Duration>[short, medium, long, extraLong, loop, ambient];

  /// Things moving within the screen: starts at once, settles slowly.
  static const Curve standard = Cubic(.2, 0, 0, 1);

  /// Things arriving or landing: the prototype's `--ease: cubic-bezier(.2,.8,.2,1)`.
  static const Curve emphasized = Cubic(.2, .8, .2, 1);

  /// Things leaving: they gather speed and are gone.
  static const Curve exit = Cubic(.4, 0, 1, 1);

  /// A restrained spring: at most a few percent past the target, then back. For indicators that slide into place.
  static const Curve settle = Cubic(.3, 1.12, .4, 1);

  /// A small pop for marks that land (the red square, a check): a little more give than [settle], still restrained.
  static const Curve pop = Cubic(.3, 1.32, .5, 1);

  /// The curves an animation may take.
  static const curves = <Curve>[standard, emphasized, exit, settle, pop];

  /// [d], or no time at all when motion is off.
  static Duration of(BuildContext context, Duration d) => Halftone.reduceMotion(context) ? Duration.zero : d;
}

/// The one grid every dot drawing is laid on, so dots read as one screen across the app.
abstract final class HInk {
  /// A small dot, a regular dot, a large dot (radius, in the 120×80 view box of the illustrations).
  static const double dotSmall = 1.6;
  static const double dot = 1.8;
  static const double dotLarge = 2.2;

  /// A dot in the drawings laid out on the 24×24 icon box (toasts, marks, the press cluster).
  static const double glyphDot = 1.3;

  /// The pitch of a dot screen.
  static const double pitch = 6;

  /// The tints of the ink a dot screen uses, light to dark.
  static const tints = <double>[.18, .38, .62, 1];

  /// How far the red plate sits off the black one, as a misregistered print does (in view box units). Fixed, so it
  /// never flickers.
  static const Offset registration = Offset(.55, -.4);

  /// How far a dot wanders from its place on the screen, at most (in view box units).
  static const double wobble = .28;

  /// How much a dot's size varies, at most (a fraction of its radius), like ink spreading on paper.
  static const double spread = .07;
}

/// `--ease: cubic-bezier(.2,.8,.2,1)`
const Curve kHalftoneEase = HMotion.emphasized;

/// Round 10: the widest a column of posts gets on a tablet or in landscape; it is centered beyond that.
const double kHalftoneReadableWidth = 680;

/// `.ind` spring, restrained in round 12 (was `cubic-bezier(.3,1.25,.4,1)`).
const Curve kHalftoneSpring = HMotion.settle;

/// `pop`/`.ck`, restrained in round 12 (was `cubic-bezier(.3,1.6,.5,1)`, a 10% overshoot).
const Curve kHalftoneOvershoot = HMotion.pop;

/// Motion durations, named after where they are used. Round 12: each is one of the [HMotion] tokens.
abstract final class HalftoneDurations {
  static const fadeIn = HMotion.medium;
  static const rise = HMotion.long;
  static const riseStep = HMotion.stagger;
  static const shim = HMotion.loop;
  static const pop = HMotion.long;
  static const burst = HMotion.long;
  static const roll = HMotion.medium;
  static const flash = HMotion.hold;
  static const page = HMotion.long;
  static const under = HMotion.long;
  static const tabUnderline = HMotion.long;
  static const navIndicator = HMotion.long;
  static const sheet = HMotion.long;
  static const scrim = HMotion.medium;
  static const toast = HMotion.medium;
  static const color = HMotion.medium;
  static const press = HMotion.short;
  static const fab = HMotion.medium;

  // Round 9: one short scale for everything that is not a prototype keyframe, so the app moves at one tempo.
  // Restrained and crisp: feedback in 150ms, small swaps in 200ms, size changes in 250ms, never over 500ms.
  /// Press feedback, small fades.
  static const quick = HMotion.short;

  /// Swapping one small thing for another (icons, labels, loading → content).
  static const snap = HMotion.short;

  /// A block growing or shrinking (expanding text, error details).
  static const expand = HMotion.medium;

  /// Dialogs and menus open fast and leave faster.
  static const dialogIn = HMotion.medium;
  static const dialogOut = HMotion.short;

  /// Sheets leave faster than they come.
  static const sheetOut = HMotion.medium;

  /// Pull to refresh: the dots settle back after a refresh.
  static const refreshSettle = HMotion.medium;

  /// One loop of an illustration (empty, offline). Loops a few times, then rests.
  static const doodleLoop = HMotion.ambient;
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
