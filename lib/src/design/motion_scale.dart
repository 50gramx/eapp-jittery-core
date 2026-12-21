import 'package:flutter/widgets.dart';

/// The one motion scale for every 50GRAMx and Carbon eApp.
///
/// Durations: fast 120 ms (hover, press, toggles), moderate 240 ms (panels,
/// sheets, card moves), slow 400 ms (ceremony beats, large reveals). Easing is
/// standard for moves and entrance for things that arrive.
///
/// Reduced motion: when the platform asks for less motion (`disableAnimations`),
/// every transition becomes [reducedFade], a short opacity change, and
/// repeating effects (shimmer, pulse) should stop. Use [of] for every
/// animation duration instead of hard-coding one.
class JitteryMotion {
  const JitteryMotion._();

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration moderate = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 400);

  /// What a reduced-motion user sees instead of any movement.
  static const Duration reducedFade = Duration(milliseconds: 120);

  static const Curve standard = Curves.easeInOutCubic;
  static const Curve entrance = Curves.easeOutCubic;

  /// True when the user or platform asks for reduced motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// The duration to use for a transition, honouring reduced motion.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? reducedFade : duration;
}
