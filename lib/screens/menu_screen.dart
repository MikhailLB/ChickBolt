import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/assets.dart';
import '../game/game_session.dart';
import 'game_screen.dart';
import 'web_view_screen.dart';

/// Title screen: start the run, buy / equip knife skins and review coins.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  void _play() {
    GameSession.instance.startRun();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const GameScreen()))
        .then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final s = GameSession.instance;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            GameAssets.bgHell,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF241636)),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x88000000), Color(0xEE120A22)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  _title(),
                  const SizedBox(height: 12),
                  _coinBar(s),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _float,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(0, math.sin(_float.value * math.pi) * 10),
                      child: child,
                    ),
                    child: Image.asset(
                      GameAssets.roastChicken,
                      width: 150,
                      height: 150,
                      errorBuilder: (_, _, _) =>
                          const SizedBox(width: 150, height: 150),
                    ),
                  ),
                  const Spacer(),
                  const _SectionLabel('KNIFE SKINS'),
                  const SizedBox(height: 10),
                  _ShopRow(onChanged: () => setState(() {})),
                  const SizedBox(height: 22),
                  _playButton(),
                  const SizedBox(height: 12),
                  _legalLinks(context),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legalLinks(BuildContext context) {
    void open(String title, String url) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WebViewScreen(title: title, url: url),
        ),
      );
    }

    Widget link(String label, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
              decoration: TextDecoration.underline,
              decorationColor: Colors.white38,
            ),
          ),
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        link(
          'Privacy Policy',
          () => open(
            'Privacy Policy',
            'https://chiickbolt.com/privacy-policy.html',
          ),
        ),
        const Text('   •   ', style: TextStyle(color: Colors.white30, fontSize: 12)),
        link(
          'Support',
          () => open('Support', 'https://chiickbolt.com/support.html'),
        ),
      ],
    );
  }

  Widget _title() {
    return const Column(
      children: [
        Text(
          'CHICK BOLT',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFD54F),
            fontSize: 46,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
            shadows: [
              Shadow(color: Color(0xFF6D4C00), blurRadius: 2, offset: Offset(2, 3)),
              Shadow(color: Colors.black87, blurRadius: 14),
            ],
          ),
        ),
        Text(
          'climb from hell to the heavens',
          style: TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 1),
        ),
      ],
    );
  }

  Widget _coinBar(GameSession s) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _pill(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(GameAssets.goldenEgg, width: 22, height: 22),
              const SizedBox(width: 6),
              Text(
                '${s.coins}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _pill(
          child: Text(
            'BEST ${s.bestScore}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _pill({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: child,
    );
  }

  Widget _playButton() {
    return SizedBox(
      width: double.infinity,
      height: 62,
      child: ElevatedButton(
        onPressed: _play,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF6F00),
          foregroundColor: Colors.white,
          elevation: 8,
          shadowColor: const Color(0xFFFF6F00),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: const Text(
          'PLAY',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white60,
        fontSize: 13,
        letterSpacing: 2,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

/// Knife-skin shop: tap to equip an owned skin or buy a locked one with coins.
class _ShopRow extends StatelessWidget {
  const _ShopRow({required this.onChanged});
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = GameSession.instance;
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: GameAssets.knives.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final owned = s.isOwned(i);
          final selected = i == s.selectedSkin;
          final price = s.priceOf(i);
          final canBuy = !owned && s.coins >= price;

          return GestureDetector(
            onTap: () {
              if (owned) {
                s.equip(i);
              } else if (canBuy) {
                s.buySkin(i);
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
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 86,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? const Color(0xFFFFB300)
                      : (owned ? Colors.white30 : Colors.white12),
                  width: selected ? 3 : 1.5,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: const Color(0xFFFFB300).withValues(alpha: 0.5),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  Expanded(
                    child: Opacity(
                      opacity: owned ? 1 : 0.55,
                      child: Image.asset(GameAssets.knives[i]),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _statusChip(owned, selected, price),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _statusChip(bool owned, bool selected, int price) {
    if (selected) {
      return const Text(
        'EQUIPPED',
        style: TextStyle(
          color: Color(0xFFFFD54F),
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      );
    }
    if (owned) {
      return const Text(
        'TAP TO USE',
        style: TextStyle(color: Colors.white70, fontSize: 10),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(GameAssets.goldenEgg, width: 12, height: 12),
        const SizedBox(width: 3),
        Text(
          '$price',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
