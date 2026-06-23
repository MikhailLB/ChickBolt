import 'package:flutter_test/flutter_test.dart';

import 'package:chickbolt/game/knife_game_controller.dart';
import 'package:chickbolt/game/level_config.dart';
import 'package:chickbolt/game/game_tuning.dart';

void main() {
  test('RunDirector builds deterministic stages', () {
    final a = RunDirector.build(5);
    final b = RunDirector.build(5);
    expect(a.stageIndex, b.stageIndex);
    expect(a.targetAsset, b.targetAsset);
    expect(a.knivesToWin, b.knivesToWin);
  });

  test('First location is hell, last is heaven', () {
    expect(RunDirector.build(0).location.name, 'Hell');
    expect(
      RunDirector.build(RunDirector.totalStages - 1).location.name,
      'Heaven',
    );
  });

  test('Every location ends with a boss', () {
    var stage = 0;
    for (final loc in RunDirector.locations) {
      stage += loc.enemyCount; // skip regular rounds
      expect(RunDirector.build(stage).isBoss, true);
      stage += 1; // step over the boss
    }
    expect(stage, RunDirector.totalStages);
  });

  test('All stages stay solvable (occupancy under budget)', () {
    final budget = Tuning.fullCircle * Tuning.maxOccupancy;
    for (var i = 0; i < RunDirector.totalStages; i++) {
      final lvl = RunDirector.build(i);
      final occupied =
          (lvl.preStuckKnives + lvl.knivesToWin) * 2 * Tuning.knifeHalfAngle +
              lvl.spikeAngles.length * 2 * Tuning.spikeHalfAngle +
              lvl.eggAngles.length * 2 * Tuning.eggHalfAngle;
      expect(occupied <= budget + 1e-9, true, reason: 'stage $i too full');
    }
  });

  test('Controller resolves a thrown knife', () {
    final c = KnifeGameController();
    c.load(RunDirector.build(0));
    c.begin();
    var guard = 0;
    while (c.phase == GamePhase.playing && guard < 500) {
      guard++;
      c.throwKnife();
      c.update(KnifeGameController.throwDuration + 0.001);
    }
    expect(c.phase == GamePhase.won || c.phase == GamePhase.dead, true);
  });
}
