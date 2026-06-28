import 'package:flutter/material.dart';

import 'assets.dart';

/// How a skin was unlocked / can be unlocked.
enum SkinSource {
  /// Free, equipped on first launch.
  starter,

  /// Bought in the shop catalog tab.
  shop,

  /// Pulled from the roulette wheel.
  roulette,

  /// Awarded after defeating a specific location boss.
  bossReward,
}

/// Rarity drives the look of the card and the roulette odds.
enum SkinRarity { common, uncommon, rare, epic, legendary }

extension SkinRarityCopy on SkinRarity {
  Color get accent {
    switch (this) {
      case SkinRarity.common:
        return const Color(0xFF9E9E9E);
      case SkinRarity.uncommon:
        return const Color(0xFF66BB6A);
      case SkinRarity.rare:
        return const Color(0xFF42A5F5);
      case SkinRarity.epic:
        return const Color(0xFFAB47BC);
      case SkinRarity.legendary:
        return const Color(0xFFFFB300);
    }
  }

  String get label {
    switch (this) {
      case SkinRarity.common:
        return 'COMMON';
      case SkinRarity.uncommon:
        return 'UNCOMMON';
      case SkinRarity.rare:
        return 'RARE';
      case SkinRarity.epic:
        return 'EPIC';
      case SkinRarity.legendary:
        return 'LEGENDARY';
    }
  }
}

/// A single knife skin in the catalog.
///
/// Skins share six base sprite files (`knives[0]..knives[5]`) and an optional
/// [tint] that the painter mixes in at draw time. This lets us ship a wide
/// catalog without packing new pixel art per skin.
class KnifeSkin {
  const KnifeSkin({
    required this.id,
    required this.name,
    required this.flavor,
    required this.baseIndex,
    required this.rarity,
    required this.source,
    this.tint,
    this.price = 0,
    this.bossLocationName,
  });

  /// Stable string identifier (used for ownership / equipped lookup).
  final String id;
  final String name;
  final String flavor;

  /// Index into [GameAssets.knives] used as the base sprite.
  final int baseIndex;
  final SkinRarity rarity;
  final SkinSource source;

  /// Optional colour mix applied to the base sprite (modulate blend).
  final Color? tint;

  /// Coin price for shop / roulette listings (ignored for starter & drops).
  final int price;

  /// Location boss that unlocks this skin (only used when source = bossReward).
  final String? bossLocationName;

  String get baseAsset => GameAssets.knives[baseIndex];
}

/// Central registry of every skin in the game.
///
/// Order is meaningful: the default skin is the first `starter` entry. Skin
/// IDs are stable strings so they can be referenced from boss drop tables and
/// from persisted state.
class SkinCatalog {
  SkinCatalog._();

  static const String defaultSkinId = 'army_blade';

  /// The full catalog — keep additions APPENDED so existing IDs stay stable.
  static final List<KnifeSkin> all = [
    // ---- starter (free) ----
    const KnifeSkin(
      id: defaultSkinId,
      name: 'Army Blade',
      flavor: 'Standard-issue combat knife — your reliable companion.',
      baseIndex: 2,
      rarity: SkinRarity.common,
      source: SkinSource.starter,
    ),

    // ---- shop catalog (buyable) ----
    const KnifeSkin(
      id: 'green_pact',
      name: 'Green Pact',
      flavor: 'Forest infantry mark — green grip, signature kit.',
      baseIndex: 3,
      rarity: SkinRarity.common,
      source: SkinSource.shop,
      price: 120,
    ),
    const KnifeSkin(
      id: 'beauty_m9',
      name: 'M9 Beautiful',
      flavor: 'Engraved bayonet — bears the maker’s sigil.',
      baseIndex: 4,
      rarity: SkinRarity.uncommon,
      source: SkinSource.shop,
      price: 220,
    ),
    const KnifeSkin(
      id: 'twin_shears',
      name: 'Twin Shears',
      flavor: 'Paired blades welded into one short scissor-knife.',
      baseIndex: 5,
      rarity: SkinRarity.uncommon,
      source: SkinSource.shop,
      price: 260,
    ),
    KnifeSkin(
      id: 'crimson_oath',
      name: 'Crimson Oath',
      flavor: 'A blade sworn in the blood of a hundred drumsticks.',
      baseIndex: 3,
      rarity: SkinRarity.rare,
      source: SkinSource.shop,
      price: 360,
      tint: const Color(0xFFFF5252),
    ),
    KnifeSkin(
      id: 'icefang',
      name: 'Icefang',
      flavor: 'Cold-forged in the high passes above the dungeon.',
      baseIndex: 4,
      rarity: SkinRarity.rare,
      source: SkinSource.shop,
      price: 420,
      tint: const Color(0xFF4FC3F7),
    ),

    // ---- roulette pool (rotates in the spin wheel) ----
    KnifeSkin(
      id: 'shadow_curve',
      name: 'Shadow Curve',
      flavor: 'Karambit reforged in ink and starless night.',
      baseIndex: 0,
      rarity: SkinRarity.epic,
      source: SkinSource.roulette,
      price: 600,
      tint: const Color(0xFF263238),
    ),
    KnifeSkin(
      id: 'jade_grin',
      name: 'Jade Grin',
      flavor: 'A karambit that hums when the queen is near.',
      baseIndex: 1,
      rarity: SkinRarity.epic,
      source: SkinSource.roulette,
      price: 600,
      tint: const Color(0xFF00BFA5),
    ),
    KnifeSkin(
      id: 'plague_canine',
      name: 'Plague Canine',
      flavor: 'Pulled from a feast nobody attended.',
      baseIndex: 5,
      rarity: SkinRarity.rare,
      source: SkinSource.roulette,
      price: 500,
      tint: const Color(0xFFB388FF),
    ),
    KnifeSkin(
      id: 'sunglow',
      name: 'Sunglow',
      flavor: 'Tempered under the eyes of the Holy Hen.',
      baseIndex: 2,
      rarity: SkinRarity.epic,
      source: SkinSource.roulette,
      price: 650,
      tint: const Color(0xFFFFE082),
    ),
    KnifeSkin(
      id: 'mythic_orchid',
      name: 'Mythic Orchid',
      flavor: 'A prize unicycle of the wheel.',
      baseIndex: 4,
      rarity: SkinRarity.legendary,
      source: SkinSource.roulette,
      price: 900,
      tint: const Color(0xFFCE93D8),
    ),

    // ---- boss rewards (one per location, in run order) ----
    KnifeSkin(
      id: 'hell_forged',
      name: 'Hell-Forged Cleaver',
      flavor: 'Reward for putting the Hell Turkey King to rest.',
      baseIndex: 5,
      rarity: SkinRarity.epic,
      source: SkinSource.bossReward,
      tint: const Color(0xFFFF6E40),
      bossLocationName: 'Hell',
    ),
    KnifeSkin(
      id: 'dungeon_iron',
      name: 'Dungeon Iron',
      flavor: 'The captain of the dungeon guard kept it on his belt.',
      baseIndex: 3,
      rarity: SkinRarity.epic,
      source: SkinSource.bossReward,
      tint: const Color(0xFF90A4AE),
      bossLocationName: 'Dungeon',
    ),
    KnifeSkin(
      id: 'forest_bow',
      name: 'Forest Bow',
      flavor: 'Whittled from a war-marshal’s discarded perch.',
      baseIndex: 4,
      rarity: SkinRarity.epic,
      source: SkinSource.bossReward,
      tint: const Color(0xFFA5D6A7),
      bossLocationName: 'Forest',
    ),
    KnifeSkin(
      id: 'royal_crown',
      name: 'Royal Crown',
      flavor: 'Pried from the Hen Queen’s coop after her last decree.',
      baseIndex: 2,
      rarity: SkinRarity.legendary,
      source: SkinSource.bossReward,
      tint: const Color(0xFFFFD54F),
      bossLocationName: 'Farm',
    ),
    KnifeSkin(
      id: 'halo_blade',
      name: 'Halo Blade',
      flavor: 'A keepsake from the Holy Hen herself.',
      baseIndex: 1,
      rarity: SkinRarity.legendary,
      source: SkinSource.bossReward,
      tint: const Color(0xFFFFF59D),
      bossLocationName: 'Heaven',
    ),
  ];

  static KnifeSkin byId(String id) =>
      all.firstWhere((s) => s.id == id, orElse: () => all.first);

  static List<KnifeSkin> bySource(SkinSource source) =>
      all.where((s) => s.source == source).toList(growable: false);

  /// Boss reward keyed by the location name reported by the level.
  static KnifeSkin? rewardForLocation(String locationName) {
    for (final s in all) {
      if (s.source == SkinSource.bossReward &&
          s.bossLocationName == locationName) {
        return s;
      }
    }
    return null;
  }

  /// Pool used by the roulette wheel. Mix of shop + roulette skins so the
  /// player can also get cheaper duplicates that are useful for spin credits.
  static List<KnifeSkin> get roulettePool {
    return all
        .where((s) =>
            s.source == SkinSource.shop || s.source == SkinSource.roulette)
        .toList(growable: false);
  }
}
