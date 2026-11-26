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
///
/// Round 12: the tree stays the same before, during and after the rise. It used to drop its transforms once the
/// dialog had opened, which rebuilt the dialog's state from scratch: whatever was typed, or a password being checked,
/// during the first 300ms was lost.
class HalftoneDialogMotion extends StatefulWidget {
  final Widget child;

  const HalftoneDialogMotion({super.key, required this.child});

  @override
  State<HalftoneDialogMotion> createState() => _HalftoneDialogMotionState();
}

class _HalftoneDialogMotionState extends State<HalftoneDialogMotion> {
  Animation<double>? _parent;
  CurvedAnimation? _curved;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (animation != _parent) {
      _curved?.dispose();
      _parent = animation;
      _curved = animation == null
          ? null
          : CurvedAnimation(parent: animation, curve: kHalftoneEase, reverseCurve: kHalftoneEase.flipped);
    }
  }

  @override
  void dispose() {
    _curved?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = _curved;
    final still = curved == null || Halftone.reduceMotion(context);
    return AnimatedBuilder(
      animation: still ? kAlwaysCompleteAnimation : curved,
      child: widget.child,
      builder: (context, child) {
        final t = still ? 1.0 : curved.value.clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: Transform.scale(scale: .98 + .02 * t, child: child),
        );
      },
    );
  }
}
