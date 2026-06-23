import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import 'game_models.dart';
import 'game_tuning.dart';
import 'level_config.dart';

enum GamePhase { intro, playing, dead, won }

/// Pure game-logic for one round. The widget feeds it [update] ticks and
/// listens for repaint notifications; it owns no rendering itself.
class KnifeGameController extends ChangeNotifier {
  KnifeGameController();

  static const double knifeHalfAngle = Tuning.knifeHalfAngle;
  static const double spikeHalfAngle = Tuning.spikeHalfAngle;
  static const double eggHalfAngle = Tuning.eggHalfAngle;
  static const double throwDuration = Tuning.throwDuration;

  /// Invoked when a golden egg is collected, with the number of coins awarded.
  void Function(int coins)? onEggCollected;

  /// Invoked whenever a knife successfully sticks into the chicken (used for
  /// sound + haptics).
  VoidCallback? onHit;

  late LevelConfig level;
  GamePhase phase = GamePhase.intro;

  double targetRotation = 0;
  double _spinDir = 1;
  double _time = 0;
  double _dirTimer = 0;
  double _burstTimer = 0;
  bool _burstActive = true;
  double _accelT = 0;
  double _chaosTimer = 0;
  double _chaosMul = 1;

  /// Seconds since the round was won — drives the shatter animation.
  double wonElapsed = 0;

  final List<StuckKnife> stuck = [];
  final List<ShieldSpike> spikes = [];
  final List<GoldenEgg> eggs = [];
  final List<Particle> particles = [];

  double? flyingProgress;

  int knivesLanded = 0;
  late int knivesRemaining;
  int eggsCollectedThisRound = 0;

  String deathReason = '';
  double shake = 0;
  double hitPulse = 0;

  int get knivesToWin => level.knivesToWin;
  bool get hasFlyingKnife => flyingProgress != null;

  void load(LevelConfig config) {
    level = config;
    phase = GamePhase.intro;
    targetRotation = 0;
    _time = 0;
    _dirTimer = 0;
    _burstTimer = 0;
    _burstActive = true;
    _accelT = 0;
    _chaosTimer = 0;
    _chaosMul = 1;
    wonElapsed = 0;
    _spinDir = (config.stageIndex.isEven) ? 1 : -1;
    stuck.clear();
    spikes.clear();
    eggs.clear();
    particles.clear();
    flyingProgress = null;
    knivesLanded = 0;
    knivesRemaining = config.knivesToWin;
    eggsCollectedThisRound = 0;
    deathReason = '';
    shake = 0;
    hitPulse = 0;

    for (final a in config.spikeAngles) {
      spikes.add(ShieldSpike(normalizeAngle(a)));
    }
    for (final a in config.eggAngles) {
      eggs.add(GoldenEgg(normalizeAngle(a)));
    }

    final rng = math.Random(config.stageIndex * 104729 + 7);
    var attempts = 0;
    while (stuck.length < config.preStuckKnives && attempts < 600) {
      attempts++;
      final a = normalizeAngle(rng.nextDouble() * 2 * math.pi);
      if (_blockedAngle(a)) continue;
      stuck.add(StuckKnife(a, fromPlayer: false));
    }

    notifyListeners();
  }

  void begin() {
    if (phase == GamePhase.intro) {
      phase = GamePhase.playing;
      notifyListeners();
    }
  }

  bool _blockedAngle(double a) {
    for (final k in stuck) {
      if (angularDistance(a, k.relAngle) < knifeHalfAngle * 2) return true;
    }
    for (final s in spikes) {
      if (angularDistance(a, s.relAngle) < spikeHalfAngle + knifeHalfAngle) {
        return true;
      }
    }
    for (final e in eggs) {
      if (angularDistance(a, e.relAngle) < eggHalfAngle + knifeHalfAngle) {
        return true;
      }
    }
    return false;
  }

  void throwKnife() {
    if (phase == GamePhase.intro) begin();
    if (phase != GamePhase.playing) return;
    if (hasFlyingKnife) return;
    if (knivesRemaining <= 0) return;
    flyingProgress = 0;
    notifyListeners();
  }

  void update(double dt) {
    if (dt <= 0) return;
    _time += dt;

    if (shake > 0) shake = math.max(0, shake - dt * 14);
    if (hitPulse > 0) hitPulse = math.max(0, hitPulse - dt * 4);
    _updateParticles(dt);

    if (phase == GamePhase.won) {
      wonElapsed += dt;
      notifyListeners();
      return;
    }
    if (phase == GamePhase.dead) {
      notifyListeners();
      return;
    }

    _advanceRotation(dt);

    if (flyingProgress != null) {
      flyingProgress = flyingProgress! + dt / throwDuration;
      if (flyingProgress! >= 1) {
        _resolveImpact();
      }
    }

    notifyListeners();
  }

  void _advanceRotation(double dt) {
    final base = level.baseSpeed;
    double speed;
    switch (level.spinStyle) {
      case SpinStyle.steady:
        speed = base;
        break;
      case SpinStyle.alternating:
        _dirTimer -= dt;
        if (_dirTimer <= 0) {
          _spinDir = -_spinDir;
          _dirTimer = 0.9 + math.Random(_time.floor()).nextDouble() * 1.6;
        }
        speed = base;
        break;
      case SpinStyle.pulsing:
        speed = base * (0.35 + 0.65 * (0.5 + 0.5 * math.sin(_time * 2.2)));
        break;
      case SpinStyle.burst:
        _burstTimer -= dt;
        if (_burstTimer <= 0) {
          _burstActive = !_burstActive;
          _burstTimer = _burstActive ? 0.8 : 0.45;
        }
        speed = _burstActive ? base * 1.6 : base * 0.05;
        break;
      case SpinStyle.accelerating:
        // Ramp up over ~2.2s then snap back to slow and repeat.
        _accelT += dt;
        if (_accelT > 2.2) _accelT = 0;
        speed = base * (0.4 + (_accelT / 2.2) * 1.8);
        break;
      case SpinStyle.pendulum:
        // Speed (and thus direction via sign) swings smoothly.
        final swing = math.sin(_time * 1.7);
        _spinDir = swing >= 0 ? 1 : -1;
        speed = base * (0.4 + swing.abs() * 1.3);
        break;
      case SpinStyle.chaotic:
        _chaosTimer -= dt;
        if (_chaosTimer <= 0) {
          final r = math.Random((_time * 1000).floor());
          _chaosTimer = 0.35 + r.nextDouble() * 0.6;
          _chaosMul = 0.4 + r.nextDouble() * 1.6;
          if (r.nextBool()) _spinDir = -_spinDir;
        }
        speed = base * _chaosMul;
        break;
      case SpinStyle.stutter:
        _burstTimer -= dt;
        if (_burstTimer <= 0) {
          _burstActive = !_burstActive;
          _burstTimer = _burstActive ? 0.55 : 0.3;
        }
        speed = _burstActive ? base * 1.35 : 0.0;
        break;
    }
    targetRotation = normalizeAngle(targetRotation + _spinDir * speed * dt);
  }

  void _resolveImpact() {
    flyingProgress = null;
    final contactRel = normalizeAngle(math.pi / 2 - targetRotation);

    // Spike → death.
    for (final s in spikes) {
      if (angularDistance(contactRel, s.relAngle) <
          spikeHalfAngle + knifeHalfAngle * 0.5) {
        deathReason = 'Hit a spike!';
        _die();
        return;
      }
    }

    // Egg → collect bonus coins, knife still sticks and counts.
    for (final e in eggs) {
      if (!e.collected &&
          angularDistance(contactRel, e.relAngle) <
              eggHalfAngle + knifeHalfAngle * 0.5) {
        e.collected = true;
        eggsCollectedThisRound++;
        final coins = 2 + math.Random().nextInt(4); // 2..5 golden eggs
        onEggCollected?.call(coins);
        _spawnImpactParticles(golden: true);
        _land(contactRel, silent: true);
        return;
      }
    }

    // Existing knife → death.
    for (final k in stuck) {
      if (angularDistance(contactRel, k.relAngle) < knifeHalfAngle * 2) {
        deathReason = 'Knives clashed!';
        _die();
        return;
      }
    }

    _land(contactRel);
  }

  void _land(double contactRel, {bool silent = false}) {
    stuck.add(StuckKnife(contactRel));
    knivesLanded++;
    knivesRemaining = math.max(0, knivesRemaining - 1);
    shake = 1.0;
    hitPulse = 1.0;
    onHit?.call();
    if (!silent) _spawnImpactParticles();
    if (knivesRemaining <= 0) {
      phase = GamePhase.won;
    }
  }

  void _die() {
    phase = GamePhase.dead;
    shake = 1.4;
    _spawnImpactParticles(deadly: true);
    notifyListeners();
  }

  Offset _boardCenter = Offset.zero;
  double _targetRadius = 100;

  void setGeometry(Offset center, double radius) {
    _boardCenter = center;
    _targetRadius = radius;
  }

  void _spawnImpactParticles({bool deadly = false, bool golden = false}) {
    final contact = _boardCenter + Offset(0, _targetRadius);
    final rng = math.Random();
    final count = deadly ? 26 : (golden ? 20 : 14);
    final color = deadly
        ? 0xFFE53935
        : (golden ? 0xFFFFD54F : 0xFFFFE082);
    for (var i = 0; i < count; i++) {
      final angle = -math.pi / 2 + (rng.nextDouble() - 0.5) * math.pi * 1.3;
      final speed = 180 + rng.nextDouble() * (deadly ? 520 : 300);
      particles.add(
        Particle(
          position: contact,
          velocity: Offset(math.cos(angle), math.sin(angle)) * speed,
          size: 3 + rng.nextDouble() * (golden ? 6 : 5),
          life: 0.4 + rng.nextDouble() * 0.5,
          color: color,
        ),
      );
    }
  }

  void _updateParticles(double dt) {
    for (final p in particles) {
      p.update(dt);
    }
    particles.removeWhere((p) => p.isDead || p.size < 0.5);
  }
}
