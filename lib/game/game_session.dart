import 'assets.dart';

/// In-memory meta state for the current app session.
///
/// Per the design the game does NOT persist between app launches: coins, owned
/// skins and scores all live only for as long as the app is running. Dying
/// restarts the run, but coins/skins earned during the session are kept so the
/// shop stays meaningful.
class GameSession {
  GameSession._();

  static final GameSession instance = GameSession._();

  /// Coin prices per knife skin. Index 2 (knife3, the plain military knife) is
  /// the free default; the karambits (0, 1) are the priciest premium skins.
  static const List<int> skinPrices = [600, 450, 0, 150, 250, 350];

  int coins = 0;
  int bestScore = 0;
  int runScore = 0;

  final Set<int> ownedSkins = {GameAssets.defaultSkin};
  int selectedSkin = GameAssets.defaultSkin;

  bool isOwned(int index) => ownedSkins.contains(index);

  int priceOf(int index) =>
      (index >= 0 && index < skinPrices.length) ? skinPrices[index] : 9999;

  /// Attempts to buy a skin; returns true on success.
  bool buySkin(int index) {
    if (isOwned(index)) return true;
    final price = priceOf(index);
    if (coins < price) return false;
    coins -= price;
    ownedSkins.add(index);
    selectedSkin = index;
    return true;
  }

  void equip(int index) {
    if (isOwned(index)) selectedSkin = index;
  }

  void addCoins(int n) => coins += n;

  void addScore(int n) {
    runScore += n;
    if (runScore > bestScore) bestScore = runScore;
  }

  /// Starts a fresh run (score back to zero). Coins & skins are preserved.
  void startRun() {
    runScore = 0;
  }

  /// Big payout for clearing the entire game.
  void grantVictoryReward() {
    runScore = 999999;
    if (runScore > bestScore) bestScore = runScore;
    coins += 100000;
  }
}
