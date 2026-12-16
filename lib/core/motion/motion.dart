/// Centralized motion architecture for Nix powered by `motor`.
///
/// Exports all Nix motion tokens, duration constants, physics curves, spring specifications,
/// and re-exports the complete `motor` package API for effortless application-wide motion management.
library;

// Hide motor's Track animation timeline class so it does not collide with Nix's music Track model.
export 'package:motor/motor.dart' hide Track;
export 'nix_curves.dart';
export 'nix_durations.dart';
export 'nix_motion_physics.dart';
export 'nix_springs.dart';
