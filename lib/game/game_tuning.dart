import 'dart:math' as math;

/// Shared gameplay constants used by both the level generator (to guarantee a
/// level is solvable) and the runtime collision logic.
class Tuning {
  Tuning._();

  /// Half-width (radians) of a knife for collision / spacing.
  static const double knifeHalfAngle = 0.12;

  /// Half-width (radians) of a spike shield.
  static const double spikeHalfAngle = 0.22;

  /// Half-width (radians) of a golden egg.
  static const double eggHalfAngle = 0.18;

  /// Seconds for a thrown knife to travel from the rack to the target.
  static const double throwDuration = 0.075;

  /// Fraction of the full circle we allow to be occupied so a level always
  /// leaves gaps to land the remaining knives.
  static const double maxOccupancy = 0.78;

  static double get fullCircle => 2 * math.pi;
}
