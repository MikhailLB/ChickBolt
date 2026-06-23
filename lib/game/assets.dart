/// Central registry of every image asset used by Chick Bolt.
///
/// Keeping the raw paths in one place makes it trivial to precache them on
/// startup and to reference them from the level configuration.
class GameAssets {
  GameAssets._();

  static const String _game = 'assets/game_assets';
  static const String _screens = 'assets/additional_screens';

  // Loading screens (two orientations).
  static const String loadingVertical =
      '$_screens/Vertical_Loading_Screen.webp';
  static const String loadingHorizontal =
      '$_screens/Horizontal_Loading_Screen.webp';

  // Backgrounds / locations.
  static const String bgFarm = '$_game/farm_backround.webp';
  static const String bgForest = '$_game/forest_backround.webp';
  static const String bgDungeon = '$_game/dungeon_backeound.webp';
  static const String bgDungeon2 = '$_game/dungeon_backround2.webp';
  static const String bgHell = '$_game/hell_backround.webp';

  // Targets (chickens / turkeys).
  static const String roastChicken = '$_game/chicken_enemy_1.webp';
  static const String enemy2 = '$_game/enemy_2.webp';
  static const String enemy3 = '$_game/enemy_3.webp';
  static const String soldier = '$_game/soldier_enemy.webp';
  static const String soldier2 = '$_game/soldier2.webp';
  static const String soldier3 = '$_game/soldier3.webp';
  static const String queenGuard = '$_game/queen_guard_enemy.webp';

  // Bosses.
  static const String queen = '$_game/queen_1.webp';
  static const String holyChicken = '$_game/holy_chicken.webp';

  // Knife skins.
  static const List<String> knives = [
    '$_game/knife1.webp',
    '$_game/knife2.webp',
    '$_game/knife3.webp',
    '$_game/knife4.webp',
    '$_game/knife5.webp',
    '$_game/knife6.webp',
  ];

  // Spikes / shields (feathers).
  static const List<String> spikes = [
    '$_game/spike.webp',
    '$_game/spike2.webp',
    '$_game/spike3.webp',
    '$_game/spike4.webp',
    '$_game/spike5.webp',
  ];

  static const String wallParticles = '$_game/wall_particles.webp';

  /// Golden egg: appears on targets as a bonus and represents earned coins.
  static const String goldenEgg = '$_game/golden_egg.png';

  /// Default (free) knife skin every run starts with (knife3 — the plain
  /// military knife). Karambit skins are premium and must be purchased.
  static const int defaultSkin = 2;

  /// Every asset that should be warmed up by the loading screen.
  static List<String> get all => [
        loadingVertical,
        loadingHorizontal,
        bgFarm,
        bgForest,
        bgDungeon,
        bgDungeon2,
        bgHell,
        roastChicken,
        enemy2,
        enemy3,
        soldier,
        soldier2,
        soldier3,
        queenGuard,
        queen,
        holyChicken,
        wallParticles,
        goldenEgg,
        ...knives,
        ...spikes,
      ];
}
