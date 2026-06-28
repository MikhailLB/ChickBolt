import 'dart:math' as math;

import 'skin_catalog.dart';

/// Result of a roulette spin, used by the shop screen to animate the wheel.
class RouletteResult {
  RouletteResult({
    required this.skin,
    required this.wasDuplicate,
    required this.refund,
  });

  final KnifeSkin skin;
  final bool wasDuplicate;
  final int refund;
}

/// In-memory meta state for the active app session.
///
/// Coins and unlocked skins persist for as long as the app stays open; dying
/// only resets the current run score. Boss-drop skins, shop purchases and
/// roulette pulls are all rolled into the same [_owned] set keyed by stable
/// skin IDs from [SkinCatalog].
class GameSession {
  GameSession._();

  static final GameSession instance = GameSession._();

  /// Cost of a single roulette spin.
  static const int rouletteSpinPrice = 200;

  /// Compensation paid out when a roulette spin produces a duplicate skin.
  static const int duplicateRefund = 90;

  int coins = 0;
  int bestScore = 0;
  int runScore = 0;

  /// Number of bosses cleared in the **current** run — used to gate dialogue
  /// and confetti elsewhere if needed.
  int bossesClearedThisRun = 0;

  /// Stable skin IDs the player owns.
  final Set<String> _owned = {SkinCatalog.defaultSkinId};
  String _equippedId = SkinCatalog.defaultSkinId;

  final math.Random _rng = math.Random();

  // ---- Read helpers ----

  Iterable<KnifeSkin> get ownedSkins =>
      SkinCatalog.all.where((s) => _owned.contains(s.id));

  KnifeSkin get equippedSkin => SkinCatalog.byId(_equippedId);

  bool isOwned(String id) => _owned.contains(id);
  bool isEquipped(String id) => _equippedId == id;

  // ---- Coins / score ----

  void addCoins(int n) => coins += n;

  void addScore(int n) {
    runScore += n;
    if (runScore > bestScore) bestScore = runScore;
  }

  /// Starts a fresh run (score back to zero, boss counter reset).
  void startRun() {
    runScore = 0;
    bossesClearedThisRun = 0;
  }

  /// Final payout for clearing the entire climb.
  void grantVictoryReward() {
    runScore = 999999;
    if (runScore > bestScore) bestScore = runScore;
    coins += 100000;
  }

  // ---- Equipping & buying ----

  bool equip(String id) {
    if (!isOwned(id)) return false;
    _equippedId = id;
    return true;
  }

  /// Buy a skin listed in the shop catalog. Returns true if the transaction
  /// completed (either purchased or already owned).
  bool buyShopSkin(String id) {
    final skin = SkinCatalog.byId(id);
    if (skin.source != SkinSource.shop) return false;
    if (isOwned(id)) return true;
    if (coins < skin.price) return false;
    coins -= skin.price;
    _owned.add(id);
    _equippedId = id;
    return true;
  }

  // ---- Boss drops ----

  /// Award the boss reward skin for [locationName] if there is one. Returns
  /// the skin granted, or null if the player already owns it / there is no
  /// reward for that location.
  KnifeSkin? grantBossDrop(String locationName) {
    bossesClearedThisRun++;
    final reward = SkinCatalog.rewardForLocation(locationName);
    if (reward == null) return null;
    if (_owned.contains(reward.id)) return null;
    _owned.add(reward.id);
    return reward;
  }

  // ---- Roulette ----

  /// Returns true if the player can afford a single roulette spin.
  bool canSpinRoulette() => coins >= rouletteSpinPrice;

  /// Pays for a spin and returns a [RouletteResult] describing the prize.
  ///
  /// Duplicates pay the player back [duplicateRefund] coins so the wheel never
  /// feels punishing. Returns null when the player cannot afford the spin.
  RouletteResult? spinRoulette() {
    if (!canSpinRoulette()) return null;
    coins -= rouletteSpinPrice;

    final pool = SkinCatalog.roulettePool;
    final weighted = <KnifeSkin>[];
    for (final s in pool) {
      // Rarer skins are scarcer: weight ~ (legendary 1, epic 2, rare 4, ...)
      final w = switch (s.rarity) {
        SkinRarity.common => 7,
        SkinRarity.uncommon => 5,
        SkinRarity.rare => 4,
        SkinRarity.epic => 2,
        SkinRarity.legendary => 1,
      };
      for (var i = 0; i < w; i++) {
        weighted.add(s);
      }
    }
    final pick = weighted[_rng.nextInt(weighted.length)];

    if (_owned.contains(pick.id)) {
      coins += duplicateRefund;
      return RouletteResult(
        skin: pick,
        wasDuplicate: true,
        refund: duplicateRefund,
      );
    }
    _owned.add(pick.id);
    return RouletteResult(skin: pick, wasDuplicate: false, refund: 0);
  }
}
