import 'dart:math' as math;
import 'dart:ui' show Offset;

/// A knife permanently embedded in the target, stored by its angle relative to
/// the target sprite (so it spins together with the chicken).
class StuckKnife {
  StuckKnife(this.relAngle, {this.fromPlayer = true});

  final double relAngle;

  /// Player-thrown knives are drawn with the active skin; pre-placed ones use
  /// the same skin too but this flag is handy for future tweaks.
  final bool fromPlayer;
}

/// A defensive spike covering an arc of the target. Hitting it is lethal.
class ShieldSpike {
  ShieldSpike(this.relAngle);

  final double relAngle;
}

/// A golden egg bonus on the target. Hitting it with a knife collects coins.
class GoldenEgg {
  GoldenEgg(this.relAngle);

  final double relAngle;
  bool collected = false;
}

/// Lightweight impact particle used for the splinter / spark bursts.
class Particle {
  Particle({
    required this.position,
    required this.velocity,
    required this.size,
    required this.life,
    required this.color,
  });

  Offset position;
  Offset velocity;
  double size;
  double life;
  final int color;

  bool get isDead => life <= 0;

  void update(double dt) {
    position += velocity * dt;
    velocity = Offset(velocity.dx * 0.96, velocity.dy + 900 * dt);
    life -= dt;
    size *= 0.97;
  }
}

/// Normalises an angle into the range [0, 2π).
double normalizeAngle(double a) {
  final twoPi = 2 * math.pi;
  a = a % twoPi;
  if (a < 0) a += twoPi;
  return a;
}

/// Smallest absolute difference between two angles (handles wrap-around).
double angularDistance(double a, double b) {
  final diff = (normalizeAngle(a) - normalizeAngle(b)).abs();
  return math.min(diff, 2 * math.pi - diff);
}
