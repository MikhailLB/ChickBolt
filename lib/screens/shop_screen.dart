import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/assets.dart';
import '../game/game_session.dart';
import '../game/skin_catalog.dart';

/// Shop with three tabs: Skins (buy), Inventory (equip), Roulette (gacha).
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A22),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            GameAssets.bgFarm,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xFF120A22)),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xDD000000), Color(0xF0120A22)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _header(),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TabBar(
                    controller: _tabs,
                    indicator: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD24A), Color(0xFFFF8A00)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    indicatorPadding: const EdgeInsets.all(4),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: const Color(0xFF1A0A00),
                    unselectedLabelColor: Colors.white70,
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                    tabs: const [
                      Tab(text: 'SKINS'),
                      Tab(text: 'INVENTORY'),
                      Tab(text: 'ROULETTE'),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _ShopTab(onChanged: () => setState(() {})),
                      _InventoryTab(onChanged: () => setState(() {})),
                      _RouletteTab(onChanged: () => setState(() {})),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    final s = GameSession.instance;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
      child: Row(
        children: [
          Material(
            color: Colors.black.withValues(alpha: 0.45),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).pop(),
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(Icons.arrow_back, color: Colors.white, size: 22),
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'SHOP',
            style: TextStyle(
              color: Color(0xFFFFD54F),
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 4,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(GameAssets.goldenEgg, width: 18, height: 18),
                const SizedBox(width: 6),
                Text(
                  '${s.coins}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Skins tab — list of buyable shop skins.
// ============================================================
class _ShopTab extends StatelessWidget {
  const _ShopTab({required this.onChanged});
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = GameSession.instance;
    final shopSkins = SkinCatalog.bySource(SkinSource.shop);
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: shopSkins.length,
      itemBuilder: (context, i) {
        final skin = shopSkins[i];
        final owned = s.isOwned(skin.id);
        final equipped = s.isEquipped(skin.id);
        final canAfford = s.coins >= skin.price;
        return _SkinCard(
          skin: skin,
          owned: owned,
          equipped: equipped,
          actionLabel: owned
              ? (equipped ? 'EQUIPPED' : 'EQUIP')
              : (canAfford ? 'BUY' : 'NOT ENOUGH'),
          actionColor: owned
              ? (equipped ? Colors.white24 : const Color(0xFF66BB6A))
              : (canAfford ? const Color(0xFFFF8A00) : Colors.red.shade400),
          subActionWidget: !owned ? _priceTag(skin.price) : null,
          onTap: () {
            if (owned) {
              s.equip(skin.id);
            } else if (canAfford) {
              s.buyShopSkin(skin.id);
              HapticFeedback.selectionClick();
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Not enough golden eggs'),
                  duration: Duration(milliseconds: 900),
                ),
              );
              return;
            }
            onChanged();
          },
        );
      },
    );
  }

  Widget _priceTag(int price) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(GameAssets.goldenEgg, width: 14, height: 14),
        const SizedBox(width: 4),
        Text(
          '$price',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// Inventory tab — every skin the player currently owns.
// ============================================================
class _InventoryTab extends StatelessWidget {
  const _InventoryTab({required this.onChanged});
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = GameSession.instance;
    final owned = s.ownedSkins.toList();
    if (owned.isEmpty) {
      return const Center(
        child: Text(
          'No skins yet',
          style: TextStyle(color: Colors.white70, fontSize: 16),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: owned.length,
      itemBuilder: (context, i) {
        final skin = owned[i];
        final equipped = s.isEquipped(skin.id);
        return _SkinCard(
          skin: skin,
          owned: true,
          equipped: equipped,
          actionLabel: equipped ? 'EQUIPPED' : 'EQUIP',
          actionColor:
              equipped ? Colors.white24 : const Color(0xFF66BB6A),
          onTap: () {
            if (!equipped) {
              s.equip(skin.id);
              HapticFeedback.selectionClick();
              onChanged();
            }
          },
        );
      },
    );
  }
}

// ============================================================
// Roulette tab — a spinning wheel that costs coins per pull.
// ============================================================
class _RouletteTab extends StatefulWidget {
  const _RouletteTab({required this.onChanged});
  final VoidCallback onChanged;

  @override
  State<_RouletteTab> createState() => _RouletteTabState();
}

class _RouletteTabState extends State<_RouletteTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;
  final List<KnifeSkin> _pool = SkinCatalog.roulettePool;
  RouletteResult? _last;
  bool _spinning = false;
  int _highlight = 0;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _spin.addListener(() {
      // Snap to a discrete pool index for the highlight animation.
      final t = Curves.easeOutCubic.transform(_spin.value);
      final virtual = (t * (_pool.length * 6)).floor();
      final idx = virtual % _pool.length;
      if (idx != _highlight) setState(() => _highlight = idx);
    });
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _doSpin() async {
    if (_spinning) return;
    final session = GameSession.instance;
    if (!session.canSpinRoulette()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not enough golden eggs to spin'),
          duration: Duration(milliseconds: 900),
        ),
      );
      return;
    }
    setState(() {
      _spinning = true;
      _last = null;
    });
    HapticFeedback.mediumImpact();

    final prize = session.spinRoulette();
    _spin
      ..reset()
      ..forward();
    await Future.delayed(_spin.duration!);

    if (!mounted) return;

    // Snap the highlight onto the actual prize for visual confirmation.
    final landed = _pool.indexWhere((s) => s.id == prize?.skin.id);
    setState(() {
      _spinning = false;
      _highlight = landed >= 0 ? landed : 0;
      _last = prize;
    });
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        children: [
          _wheel(),
          const SizedBox(height: 16),
          _spinButton(),
          const SizedBox(height: 16),
          if (_last != null) _prizeCard(_last!),
          const SizedBox(height: 8),
          const Text(
            'Each spin reveals a random knife skin.\n'
            'Duplicates are refunded as golden eggs.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _wheel() {
    return SizedBox(
      height: 230,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _pool.length,
        itemBuilder: (context, i) {
          final s = _pool[i];
          final highlighted = i == _highlight;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
            width: 110,
            transform: highlighted
                ? (Matrix4.identity()..scaleByDouble(1.08, 1.08, 1.0, 1.0))
                : Matrix4.identity(),
            transformAlignment: Alignment.center,
            child: _miniCard(s, highlighted: highlighted),
          );
        },
      ),
    );
  }

  Widget _miniCard(KnifeSkin skin, {required bool highlighted}) {
    final glow = highlighted
        ? [
            BoxShadow(
              color: skin.rarity.accent.withValues(alpha: 0.65),
              blurRadius: 26,
              spreadRadius: 2,
            ),
          ]
        : <BoxShadow>[];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted ? skin.rarity.accent : Colors.white24,
          width: highlighted ? 2.5 : 1.5,
        ),
        boxShadow: glow,
      ),
      child: Column(
        children: [
          Expanded(child: _SkinPreview(skin: skin)),
          const SizedBox(height: 6),
          Text(
            skin.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            skin.rarity.label,
            style: TextStyle(
              color: skin.rarity.accent,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _spinButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFD24A), Color(0xFFFF6F00)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF9500).withValues(alpha: 0.4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _spinning ? null : _doSpin,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.casino_rounded, color: Color(0xFF1A0A00)),
                const SizedBox(width: 10),
                Text(
                  _spinning ? 'SPINNING...' : 'SPIN',
                  style: const TextStyle(
                    color: Color(0xFF1A0A00),
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Image.asset(GameAssets.goldenEgg,
                          width: 14, height: 14),
                      const SizedBox(width: 4),
                      Text(
                        '${GameSession.rouletteSpinPrice}',
                        style: const TextStyle(
                          color: Color(0xFF1A0A00),
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _prizeCard(RouletteResult r) {
    final accent = r.skin.rarity.accent;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent, width: 2),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: _SkinPreview(skin: r.skin),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.wasDuplicate ? 'Duplicate!' : 'New skin unlocked!',
                  style: TextStyle(
                    color: accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  r.skin.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (r.wasDuplicate)
                  Text(
                    'Refund +${r.refund}',
                    style: const TextStyle(
                      color: Color(0xFFFFD54F),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Shared widgets
// ============================================================

class _SkinCard extends StatelessWidget {
  const _SkinCard({
    required this.skin,
    required this.owned,
    required this.equipped,
    required this.actionLabel,
    required this.actionColor,
    required this.onTap,
    this.subActionWidget,
  });

  final KnifeSkin skin;
  final bool owned;
  final bool equipped;
  final String actionLabel;
  final Color actionColor;
  final VoidCallback onTap;
  final Widget? subActionWidget;

  @override
  Widget build(BuildContext context) {
    final accent = skin.rarity.accent;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: equipped ? const Color(0xFFFFB300) : accent,
            width: equipped ? 2.6 : 1.6,
          ),
          boxShadow: equipped
              ? [
                  BoxShadow(
                    color: const Color(0xFFFFB300).withValues(alpha: 0.5),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accent.withValues(alpha: 0.6)),
              ),
              child: Text(
                skin.rarity.label,
                style: TextStyle(
                  color: accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Opacity(
                opacity: owned ? 1 : 0.55,
                child: _SkinPreview(skin: skin),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              skin.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: actionColor.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1.4,
                    ),
                  ),
                  if (subActionWidget != null) ...[
                    const SizedBox(height: 2),
                    subActionWidget!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkinPreview extends StatelessWidget {
  const _SkinPreview({required this.skin});
  final KnifeSkin skin;

  @override
  Widget build(BuildContext context) {
    Widget img = Image.asset(skin.baseAsset, fit: BoxFit.contain);
    if (skin.tint != null) {
      img = ColorFiltered(
        colorFilter: ColorFilter.mode(skin.tint!, BlendMode.modulate),
        child: img,
      );
    }
    return Transform.rotate(
      // Lay the knife at a slight tilt to fit the card silhouette.
      angle: math.pi * -0.05,
      child: img,
    );
  }
}
