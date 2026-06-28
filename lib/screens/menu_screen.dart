import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/assets.dart';
import '../game/game_session.dart';
import '../game/lore.dart';
import 'game_screen.dart';
import 'lore_screen.dart';
import 'shop_screen.dart';
import 'web_view_screen.dart';

/// Title screen. From here the player can start a run, open the shop or read
/// the lore. Coins / best score are shown at the top.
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

  void _openShop() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ShopScreen()))
        .then((_) => setState(() {}));
  }

  void _openLore() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const LoreScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            GameAssets.bgHell,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xFF241636)),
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
                  const SizedBox(height: 6),
                  Text(
                    LoreBook.tagline,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _coinBar(GameSession.instance),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _float,
                    builder: (context, child) => Transform.translate(
                      offset:
                          Offset(0, math.sin(_float.value * math.pi) * 10),
                      child: child,
                    ),
                    child: Image.asset(
                      GameAssets.roastChicken,
                      width: 140,
                      height: 140,
                      errorBuilder: (_, _, _) =>
                          const SizedBox(width: 140, height: 140),
                    ),
                  ),
                  const Spacer(),
                  _playButton(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _SecondaryButton(
                          icon: Icons.storefront,
                          label: 'SHOP',
                          color: const Color(0xFFFF8A00),
                          onTap: _openShop,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SecondaryButton(
                          icon: Icons.menu_book_rounded,
                          label: 'LORE',
                          color: const Color(0xFF7E57C2),
                          onTap: _openLore,
                        ),
                      ),
                    ],
                  ),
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
        const Text('   •   ',
            style: TextStyle(color: Colors.white30, fontSize: 12)),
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
              Shadow(
                  color: Color(0xFF6D4C00),
                  blurRadius: 2,
                  offset: Offset(2, 3)),
              Shadow(color: Colors.black87, blurRadius: 14),
            ],
          ),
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
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18)),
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

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
