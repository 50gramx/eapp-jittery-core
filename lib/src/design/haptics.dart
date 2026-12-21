import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Haptic feedback for primary actions, one word per meaning.
///
/// - [selection]: a choice moved (tab, toggle, picker step).
/// - [success]: an action completed (saved, sent, accepted).
/// - [error]: an action failed or was refused.
///
/// Haptics exist only on Android and iOS. Web, desktop and test runs do
/// nothing, so calling these from shared code is always safe.
class JitteryHaptics {
  const JitteryHaptics._();

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static void selection() {
    if (_supported) HapticFeedback.selectionClick();
  }

  static void success() {
    if (_supported) HapticFeedback.lightImpact();
  }

  static void error() {
    if (_supported) HapticFeedback.heavyImpact();
  }
}
