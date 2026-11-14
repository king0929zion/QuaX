// Light haptic feedback on the taps that change something, governed by the accessibility preference.
import 'package:flutter/services.dart';

abstract final class HalftoneHaptics {
  /// Mirrors the "haptic feedback" preference; the app shell keeps it in step.
  static bool enabled = true;

  /// A tick, for selecting: switching tabs, toggles, choices.
  static Future<void> selection() async {
    if (enabled) await HapticFeedback.selectionClick();
  }

  /// A light knock, for acting: like, save, opening a long-press menu, pulling to refresh.
  static Future<void> light() async {
    if (enabled) await HapticFeedback.lightImpact();
  }
}
