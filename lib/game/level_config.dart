import 'dart:math' as math;

import 'assets.dart';
import 'game_tuning.dart';

/// How the target rotates during a level.
enum SpinStyle {
  /// Constant speed, one direction.
  steady,

  /// Flips direction at random intervals.
  alternating,

  /// Speed eases up and down (sine).
  pulsing,

  /// Fast bursts separated by brief pauses.
  burst,

  /// Speed ramps up, snaps back to slow, repeats.
  accelerating,

  /// Swings back and forth like a pendulum.
  pendulum,

  /// Frequent random speed + direction changes.
  chaotic,

  /// Spins, freezes for a beat, spins again.
  stutter,
}

/// A visual + behavioural theme that spans several enemy rounds and one boss.
class GameLocation {
  const GameLocation({
    required this.name,
    required this.background,
    required this.proceduralSky,
    required this.enemies,
    required this.boss,
    required this.spikeAssets,
    required this.enemyCount,
  });

  final String name;

  /// Background asset, or empty when [proceduralSky] paints the heaven gradient.
  final String background;
  final bool proceduralSky;

  final List<String> enemies;
  final String boss;
  final List<String> spikeAssets;

  /// Regular enemies to clear before the boss appears.
  final int enemyCount;
}

/// Fully resolved configuration for a single playable round (one target).
class LevelConfig {
  const LevelConfig({
    required this.stageIndex,
    required this.location,
    required this.locationIndex,
    required this.roundWithin,
    required this.targetAsset,
    required this.isBoss,
    required this.knivesToWin,
    required this.preStuckKnives,
    required this.spikeAngles,
    required this.spikeAsset,
    required this.eggAngles,
    required this.spinStyle,
    required this.baseSpeed,
    required this.targetScale,
  });

  final int stageIndex;
  final GameLocation location;
  final int locationIndex;

  /// Zero-based index of this round within its location.
  final int roundWithin;
  final String targetAsset;
  final bool isBoss;

  final int knivesToWin;
  final int preStuckKnives;
  final List<double> spikeAngles;
  final String spikeAsset;
  final List<double> eggAngles;
  final SpinStyle spinStyle;
  final double baseSpeed;
  final double targetScale;

  /// e.g. "Enemy 3 / 5".
  String get roundLabel =>
      isBoss ? 'BOSS' : 'Enemy ${roundWithin + 1} / ${location.enemyCount}';
}

/// Builds the ordered run of locations (bottom → top: dungeon … heaven) and
/// resolves any stage on demand. The run is finite: clearing the heaven boss
/// completes the game.
class RunDirector {
  RunDirector._();

  /// Locations from the bottom (hell) climbing all the way up to the heavens.
  /// Each location uses its own themed roster of chickens + a unique boss.
  static final List<GameLocation> locations = [
    GameLocation(
      name: 'Hell',
      background: GameAssets.bgHell,
      proceduralSky: false,
      enemies: [GameAssets.roastChicken, GameAssets.enemy3, GameAssets.soldier3],
      boss: GameAssets.enemy2,
      spikeAssets: [GameAssets.spikes[4], GameAssets.spikes[3], GameAssets.spikes[2]],
      enemyCount: 5,
    ),
    GameLocation(
      name: 'Dungeon',
      background: GameAssets.bgDungeon,
      proceduralSky: false,
      enemies: [GameAssets.soldier2, GameAssets.soldier3, GameAssets.enemy3],
      boss: GameAssets.soldier,
      spikeAssets: [GameAssets.spikes[4], GameAssets.spikes[1], GameAssets.spikes[3]],
      enemyCount: 8,
    ),
    GameLocation(
      name: 'Forest',
      background: GameAssets.bgForest,
      proceduralSky: false,
      enemies: [GameAssets.soldier2, GameAssets.enemy3, GameAssets.enemy2],
      boss: GameAssets.queenGuard,
      spikeAssets: [GameAssets.spikes[0], GameAssets.spikes[1], GameAssets.spikes[3]],
      enemyCount: 11,
    ),
    GameLocation(
      name: 'Farm',
      background: GameAssets.bgFarm,
      proceduralSky: false,
      enemies: [GameAssets.roastChicken, GameAssets.enemy3, GameAssets.enemy2],
      boss: GameAssets.queen,
      spikeAssets: [GameAssets.spikes[0], GameAssets.spikes[1]],
      enemyCount: 14,
    ),
    GameLocation(
      name: 'Heaven',
      background: '',
      proceduralSky: true,
      enemies: [GameAssets.queen, GameAssets.queenGuard, GameAssets.soldier],
      boss: GameAssets.holyChicken,
      spikeAssets: [GameAssets.spikes[0], GameAssets.spikes[3], GameAssets.spikes[4]],
      enemyCount: 17,
    ),
  ];

  static int stagesIn(GameLocation loc) => loc.enemyCount + 1;

  static int get totalStages =>
      locations.fold(0, (sum, l) => sum + stagesIn(l));

  static GameLocation locationForStage(int stageIndex) {
    var idx = stageIndex;
    for (final loc in locations) {
      final n = stagesIn(loc);
      if (idx < n) return loc;
      idx -= n;
    }
    return locations.last;
  }

  static int locationIndexForStage(int stageIndex) {
    var idx = stageIndex;
    for (var i = 0; i < locations.length; i++) {
      final n = stagesIn(locations[i]);
      if (idx < n) return i;
      idx -= n;
    }
    return locations.length - 1;
  }

  /// Builds a deterministic level for [stageIndex] (looping the last location
  /// defensively if asked beyond the end).
  static LevelConfig build(int stageIndex) {
    final clamped = stageIndex.clamp(0, totalStages - 1);
    final rng = math.Random(clamped * 7919 + 13);

    // Resolve location + position within it.
    var idx = clamped;
    var locIndex = 0;
    for (var i = 0; i < locations.length; i++) {
      final n = stagesIn(locations[i]);
      if (idx < n) {
        locIndex = i;
        break;
      }
      idx -= n;
    }
    final location = locations[locIndex];
    final roundWithin = idx;
    final isBoss = roundWithin == location.enemyCount;

    final difficulty = clamped.toDouble();

    final targetAsset = isBoss
        ? location.boss
        : location.enemies[rng.nextInt(location.enemies.length)];

    // Spin pattern unlocks trickier behaviour as you climb.
    final SpinStyle spin;
    if (isBoss) {
      const bossPool = [
        SpinStyle.burst,
        SpinStyle.accelerating,
        SpinStyle.chaotic,
        SpinStyle.pendulum,
        SpinStyle.stutter,
      ];
      spin = locIndex == 0
          ? SpinStyle.alternating
          : bossPool[clamped % bossPool.length];
    } else if (locIndex == 0 && roundWithin < 2) {
      spin = SpinStyle.steady;
    } else if (difficulty < 6) {
      const easy = [SpinStyle.steady, SpinStyle.alternating, SpinStyle.pulsing];
      spin = easy[rng.nextInt(easy.length)];
    } else {
      const pool = [
        SpinStyle.steady,
        SpinStyle.alternating,
        SpinStyle.pulsing,
        SpinStyle.burst,
        SpinStyle.accelerating,
        SpinStyle.pendulum,
        SpinStyle.chaotic,
        SpinStyle.stutter,
      ];
      spin = pool[rng.nextInt(pool.length)];
    }

    final speed = (0.95 + difficulty * 0.045 + locIndex * 0.12 +
            (isBoss ? 0.5 : 0.0))
        .clamp(0.85, 3.1)
        .toDouble();

    var knivesToWin = isBoss
        ? (9 + locIndex).clamp(9, 12).toInt()
        : (4 + locIndex + (roundWithin ~/ 3)).clamp(4, 9).toInt();

    var preStuck = isBoss
        ? 1 + rng.nextInt(2)
        : (locIndex < 1 && roundWithin < 2
            ? 0
            : rng.nextInt((locIndex + 1).clamp(1, 3) + 1));

    final maxSpikes = isBoss
        ? (2 + locIndex).clamp(2, 4)
        : (locIndex + (roundWithin ~/ 3)).clamp(0, 4);
    var spikeCount = maxSpikes <= 0 ? 0 : rng.nextInt(maxSpikes + 1);

    // Eggs are a frequent bonus so the shop economy actually flows: most
    // regular rounds carry at least one, with a chance of a second.
    var eggCount = isBoss
        ? (1 + (rng.nextDouble() < 0.5 ? 1 : 0))
        : (rng.nextDouble() < 0.8 ? 1 : 0) +
            (rng.nextDouble() < 0.4 ? 1 : 0);

    // Enforce solvability: keep total occupancy under the budget.
    final budget = Tuning.fullCircle * Tuning.maxOccupancy;
    double occupied() =>
        (preStuck + knivesToWin) * 2 * Tuning.knifeHalfAngle +
        spikeCount * 2 * Tuning.spikeHalfAngle +
        eggCount * 2 * Tuning.eggHalfAngle;
    while (occupied() > budget) {
      if (spikeCount > 0) {
        spikeCount--;
      } else if (preStuck > 0) {
        preStuck--;
      } else if (eggCount > 0) {
        eggCount--;
      } else if (knivesToWin > 4) {
        knivesToWin--;
      } else {
        break;
      }
    }

    final spikeAngles = _spread(spikeCount, rng, 0.0);
    // Keep eggs well clear of the spikes so they never hide inside a hazard.
    final eggAngles = _placeEggs(eggCount, rng, spikeAngles);
    final spikeAsset =
        location.spikeAssets[rng.nextInt(location.spikeAssets.length)];

    final scale = isBoss ? 1.18 : 1.0;

    return LevelConfig(
      stageIndex: clamped,
      location: location,
      locationIndex: locIndex,
      roundWithin: roundWithin,
      targetAsset: targetAsset,
      isBoss: isBoss,
      knivesToWin: knivesToWin,
      preStuckKnives: preStuck,
      spikeAngles: spikeAngles,
      spikeAsset: spikeAsset,
      eggAngles: eggAngles,
      spinStyle: spin,
      baseSpeed: speed,
      targetScale: scale,
    );
  }

  /// Places eggs on the rim while keeping a generous angular gap from every
  /// spike (and from other eggs) so an egg never spawns underneath a hazard.
  static List<double> _placeEggs(
    int count,
    math.Random rng,
    List<double> spikes,
  ) {
    if (count <= 0) return const [];
    // Visual clearance: half a spike + half an egg + comfortable margin.
    final gapToSpike = Tuning.spikeHalfAngle + Tuning.eggHalfAngle + 0.45;
    final gapToEgg = Tuning.eggHalfAngle * 2 + 0.3;
    final result = <double>[];
    var attempts = 0;
    while (result.length < count && attempts < 400) {
      attempts++;
      final a = rng.nextDouble() * Tuning.fullCircle;
      final clashSpike = spikes.any((s) => _angDist(a, s) < gapToSpike);
      if (clashSpike) continue;
      final clashEgg = result.any((e) => _angDist(a, e) < gapToEgg);
      if (clashEgg) continue;
      result.add(a);
    }
    return result;
  }

  static double _angDist(double a, double b) {
    final twoPi = Tuning.fullCircle;
    var d = ((a - b) % twoPi).abs();
    if (d > twoPi - d) d = twoPi - d;
    return d;
  }

  /// Evenly distributes [count] angles around the circle with jitter and a
  /// per-feature phase offset so spikes and eggs don't perfectly align.
  static List<double> _spread(int count, math.Random rng, double phase) {
    if (count <= 0) return const [];
    final step = Tuning.fullCircle / count;
    final start = phase + rng.nextDouble() * Tuning.fullCircle;
    return List.generate(count, (i) {
      final jitter = (rng.nextDouble() - 0.5) * step * 0.35;
      return start + step * i + jitter;
    });
  }
}
