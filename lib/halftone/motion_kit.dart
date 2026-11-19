// Round 9 motion kit: one tempo for every sheet, dialog and menu of the app, and the switch that stills them.
//
//   sheets   rise on the Halftone ease in .5s, leave in .32s
//   dialogs  fade and rise 10px from 98% in .22s, leave in .16s
//   menus    drop in .22s, leave in .16s
//
// With the system "remove animations" or the QuaX "disable animations" preference, every one appears at once.
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/tokens.dart';

abstract final class HalftoneMotionStyles {
  /// For `showModalBottomSheet(sheetAnimationStyle: …)`.
  static AnimationStyle sheet(BuildContext context) => Halftone.reduceMotion(context)
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          duration: HalftoneDurations.sheet,
          reverseDuration: HalftoneDurations.sheetOut,
          curve: kHalftoneEase,
          reverseCurve: kHalftoneEase.flipped,
        );

  /// For `PopupMenuButton(popUpAnimationStyle: …)`.
  static AnimationStyle menu(BuildContext context) => Halftone.reduceMotion(context)
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          duration: HalftoneDurations.dialogIn,
          reverseDuration: HalftoneDurations.dialogOut,
          curve: kHalftoneEase,
        );

  /// For `showDialog(animationStyle: …)`.
  static AnimationStyle dialog(BuildContext context) => Halftone.reduceMotion(context)
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          duration: HalftoneDurations.dialogIn,
          reverseDuration: HalftoneDurations.dialogOut,
          curve: kHalftoneEase,
        );
}

/// `showDialog` with the Halftone tempo: the dialog fades in while it rises 10px and grows from 98%.
Future<T?> showHalftoneDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    animationStyle: HalftoneMotionStyles.dialog(context),
    builder: (context) => HalftoneDialogMotion(child: Builder(builder: builder)),
  );
}

/// Rises and grows the dialog with its route's animation. Still when motion is off.
class HalftoneDialogMotion extends StatelessWidget {
  final Widget child;

  const HalftoneDialogMotion({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || Halftone.reduceMotion(context)) return child;
    final curved = CurvedAnimation(parent: animation, curve: kHalftoneEase, reverseCurve: kHalftoneEase.flipped);
    return AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, child) {
        final t = curved.value;
        if (t >= 1) return child!;
        return Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: Transform.scale(scale: .98 + .02 * t, child: child),
        );
      },
    );
  }
}
