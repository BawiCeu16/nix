import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:motor/motor.dart';
import 'package:nix_design/nix_design.dart' show NixMotion, NixMotionCurve;
import 'nix_durations.dart';

/// Standardized `motor`-backed animation curves and [CurvedMotion] presets for Nix.
@immutable
abstract final class NixCurves {
  const NixCurves._();

  // --- Motor-Backed Nix Curves ---
  /// Signature bouncing spatial curve backed by Motor [NixMotion.expressive].
  static const Curve bouncing = NixMotionCurve(
    motion: NixMotion.expressive,
    durationSeconds: 0.44,
  );

  /// Springy overshoot curve backed by Motor [NixMotion.expressive] for tactile pops & scales.
  static const Curve springy = NixMotionCurve(
    motion: NixMotion.expressive,
    durationSeconds: 0.36,
    clamp: false,
  );

  /// Snappy curve backed by Motor [NixMotion.snappy] for quick list updates and chips.
  static const Curve snappy = NixMotionCurve(
    motion: NixMotion.snappy,
    durationSeconds: 0.32,
    clamp: false,
  );

  // --- Motor-Backed Expressive Easing Curves ---
  /// Expressive spatial curve backed by Motor [NixMotion.spatial].
  static const Curve expressiveEmphasized = NixMotionCurve(
    motion: NixMotion.spatial,
    durationSeconds: 0.38,
  );

  /// Expressive smooth landing curve backed by Motor [NixMotion.smooth].
  static const Curve expressiveDecelerated = NixMotionCurve(
    motion: NixMotion.smooth,
    durationSeconds: 0.36,
  );

  /// Expressive crisp exit curve backed by Motor [NixMotion.effects].
  static const Curve expressiveAccelerated = NixMotionCurve(
    motion: NixMotion.effects,
    durationSeconds: 0.24,
  );

  // --- Standard Flutter Utilities ---
  /// Smooth ease curve backed by Motor [NixMotion.standard].
  static const Curve standard = NixMotion.standardCurve;

  /// Smooth decelerate curve backed by Motor [NixMotion.smooth].
  static const Curve standardDecelerate = NixMotion.standardCurve;

  /// Crisp accelerate/effects curve backed by Motor [NixMotion.effects].
  static const Curve standardAccelerate = NixMotionCurve(
    motion: NixMotion.effects,
    durationSeconds: 0.24,
  );

  /// Linear curve for constant speed animations like CD rotation.
  static const Curve linear = Curves.linear;
}

/// Pre-configured Motor [Motion] presets aligned with [NixDurations].
@immutable
abstract final class NixCurvedMotions {
  const NixCurvedMotions._();

  /// Quick motor spatial motion for track swiping and immediate UI changes.
  static final Motion fast = NixMotion.spatialFast.scaleTo(NixDurations.fast);

  /// Short motor spatial motion for button scale feedback and chip toggles.
  static final Motion short = NixMotion.spatial.scaleTo(NixDurations.short);

  /// Medium motor smooth motion for Miniplayer expansion, modal dialogs, and drawer menus.
  static const Motion medium = NixMotion.smooth;

  /// Long motor expressive motion for page transitions and lyrics view transitions.
  static final Motion long = NixMotion.expressive.scaleTo(NixDurations.long);

  /// Bouncy motor expressive spring for signature bounce motion.
  static const Motion bouncy = NixMotion.expressive;

  /// Snappy motor spring for fast list item updates.
  static const Motion snappy = NixMotion.snappy;
}
