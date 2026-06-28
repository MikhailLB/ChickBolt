import 'dart:math' as math;

import 'level_config.dart';

/// One spoken line shown in a chicken speech bubble.
class ChickenLine {
  const ChickenLine(this.text);
  final String text;
}

/// A short scripted exchange a boss says when the player meets them.
class BossScript {
  const BossScript({
    required this.bossName,
    required this.intro,
    required this.tauntOnHit,
    required this.defeat,
  });

  /// Display name shown above the bubble (e.g. "The Hen Queen").
  final String bossName;

  /// Up to three lines played in order when the boss round starts.
  final List<ChickenLine> intro;

  /// Optional taunts played when a knife lands cleanly. Picked at random so
  /// they don't repeat in order.
  final List<ChickenLine> tauntOnHit;

  /// Single line shown on the defeat overlay before the BOSS DROP modal.
  final ChickenLine defeat;
}

/// Static script database. Lookup is by `location.name` for bosses and by
/// `targetAsset` (string) for regular enemies — there are only a handful of
/// recurring sprites so this stays compact.
class ChickenChatter {
  ChickenChatter._();

  // ---- Common chicken lines ----
  // Picked at random when a non-boss round starts. They are intentionally a
  // little chaotic — the chickens are not great at speeches.
  static const List<ChickenLine> _commonGreets = [
    ChickenLine("Bok bok! You'll never crack me!"),
    ChickenLine("Try not to flinch, soft-hand."),
    ChickenLine("My feathers laugh at your steel."),
    ChickenLine("So another knife-thrower climbs. We have a graveyard for those."),
    ChickenLine("Stab me and the next one comes out twice as angry."),
    ChickenLine("This is fine. Everything is fine."),
    ChickenLine("Hatched in fire, fed on fear. Your turn."),
    ChickenLine("Throw, then. We have nothing else going on today."),
    ChickenLine("Mind the spikes. They were my grandmother's."),
    ChickenLine("If you miss, the egg keeps the gold."),
  ];

  // ---- Boss scripts, keyed by location.name ----
  static const Map<String, BossScript> _bossByLocation = {
    'Hell': BossScript(
      bossName: 'The Hell Turkey King',
      intro: [
        ChickenLine("You smell that smoke, knife-thrower?"),
        ChickenLine("That's the last hundred climbers who tried this floor."),
        ChickenLine("Step right up — I'll season you myself."),
      ],
      tauntOnHit: [
        ChickenLine("Tickles."),
        ChickenLine("Hotter than that, please."),
        ChickenLine("Sharpen up, baby blade."),
      ],
      defeat: ChickenLine("...so the legends were true. Climb on, then."),
    ),
    'Dungeon': BossScript(
      bossName: 'The Iron Captain',
      intro: [
        ChickenLine("Halt. State your business."),
        ChickenLine("Throwing knives at the watch? Bold."),
        ChickenLine("The dungeon does not let visitors leave."),
      ],
      tauntOnHit: [
        ChickenLine("Glancing blow."),
        ChickenLine("My armor remembers."),
        ChickenLine("Plate is heavier than you think."),
      ],
      defeat: ChickenLine("...the gates are yours. For now."),
    ),
    'Forest': BossScript(
      bossName: "Queen's Guard",
      intro: [
        ChickenLine("The forest has eyes. Mine, mostly."),
        ChickenLine("I have served Her Majesty for thirty winters."),
        ChickenLine("I will not be the one who lets you pass."),
      ],
      tauntOnHit: [
        ChickenLine("My oath outlasts your blades."),
        ChickenLine("Steady aim. Steadier shield."),
        ChickenLine("Try the heart, climber."),
      ],
      defeat: ChickenLine("Tell Her Majesty... I held the path as long as I could."),
    ),
    'Farm': BossScript(
      bossName: 'The Hen Queen',
      intro: [
        ChickenLine("How dare you set foot in my coop."),
        ChickenLine("I have outlived four reckonings."),
        ChickenLine("I will outlive you in the time it takes to cluck."),
      ],
      tauntOnHit: [
        ChickenLine("Insolent!"),
        ChickenLine("My crown is heavier than your knife."),
        ChickenLine("Bring more steel next time."),
      ],
      defeat: ChickenLine("...impossible. The throne... it shifts..."),
    ),
    'Heaven': BossScript(
      bossName: 'The Holy Hen',
      intro: [
        ChickenLine("Welcome, climber. Few make it this far."),
        ChickenLine("There is no anger left in me — only the choice."),
        ChickenLine("Throw. End the cycle. Or fail and begin again."),
      ],
      tauntOnHit: [
        ChickenLine("Hmm."),
        ChickenLine("So be it."),
        ChickenLine("Your hand does not waver."),
      ],
      defeat:
          ChickenLine("Then it ends. The climb is yours. The sky is yours."),
    ),
  };

  /// Picks a line for the current level. Bosses receive their scripted
  /// [BossScript.intro] (we only return the first line — the UI will animate
  /// through the remaining intro lines on its own). Regular enemies get a
  /// random common line seeded by stage index so re-throws in the same round
  /// keep the same banter.
  static ChickenLine? greetingFor(LevelConfig level) {
    if (level.isBoss) {
      final script = _bossByLocation[level.location.name];
      if (script != null && script.intro.isNotEmpty) {
        return script.intro.first;
      }
      return null;
    }
    final rng = math.Random(level.stageIndex * 131 + 17);
    return _commonGreets[rng.nextInt(_commonGreets.length)];
  }

  /// Full intro script for a boss level (1-3 lines). Empty for non-bosses.
  static List<ChickenLine> bossIntro(LevelConfig level) {
    if (!level.isBoss) return const [];
    final script = _bossByLocation[level.location.name];
    return script?.intro ?? const [];
  }

  /// Random taunt to flash when a knife lands on a boss. Returns null for
  /// regular enemies so the HUD stays calm.
  static ChickenLine? bossTaunt(LevelConfig level, int landedCount) {
    if (!level.isBoss) return null;
    final script = _bossByLocation[level.location.name];
    if (script == null || script.tauntOnHit.isEmpty) return null;
    // Show a taunt every other hit and the very first one, to keep the rhythm.
    if (landedCount > 1 && landedCount.isOdd) return null;
    final rng = math.Random(level.stageIndex * 911 + landedCount);
    return script.tauntOnHit[rng.nextInt(script.tauntOnHit.length)];
  }

  /// Defeat line shown briefly on the boss-drop overlay.
  static ChickenLine? defeatLineFor(LevelConfig level) {
    if (!level.isBoss) return null;
    return _bossByLocation[level.location.name]?.defeat;
  }

  /// Boss display name (e.g. "The Hen Queen") used by the boss intro card.
  static String bossNameFor(LevelConfig level) {
    if (!level.isBoss) return level.location.name;
    return _bossByLocation[level.location.name]?.bossName ??
        '${level.location.name} Boss';
  }
}
