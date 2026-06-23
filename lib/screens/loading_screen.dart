import 'package:flutter/material.dart';

import '../game/assets.dart';
import '../game/image_store.dart';
import '../game/sfx.dart';
import '../main.dart';
import 'menu_screen.dart';

/// Splash / asset-warmup screen. Shown in BOTH orientations (the game itself is
/// portrait-only) with an animated "loading…" label and a progress bar.
class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  double _progress = 0;
  bool _done = false;

  late final AnimationController _dots;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    allowAllOrientations();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _boot();
    // Absolute safety net: no matter what happens during warmup, never leave
    // the player stuck on the loading screen.
    Future.delayed(const Duration(seconds: 25), _goToMenu);
  }

  bool _navigated = false;

  Future<void> _boot() async {
    // Warm up assets, but never let a hang or a bad asset block startup: cap the
    // whole warmup with a timeout and proceed regardless.
    try {
      await ImageStore.instance
          .loadAll(
            GameAssets.all,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('LoadingScreen: asset warmup issue: $e');
    }
    try {
      await Sfx.instance.warmUp().timeout(const Duration(seconds: 3));
    } catch (_) {}

    // Hold on a full bar briefly so it never flashes by.
    await Future.delayed(const Duration(milliseconds: 350));
    if (mounted) setState(() => _done = true);

    try {
      await lockPortrait();
    } catch (_) {}
    await Future.delayed(const Duration(milliseconds: 250));
    _goToMenu();
  }

  void _goToMenu() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => const MenuScreen(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _dots.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A22),
      body: OrientationBuilder(
        builder: (context, orientation) {
          final isPortrait = orientation == Orientation.portrait;
          final image = isPortrait
              ? GameAssets.loadingVertical
              : GameAssets.loadingHorizontal;
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                image,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF241636), Color(0xFF120A22)],
                    ),
                  ),
                ),
              ),
              // Bottom gradient for legibility of the progress UI.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xCC000000)],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: isPortrait ? 56 : 28,
                    left: 32,
                    right: 32,
                  ),
                  child: _buildLoadingUi(isPortrait),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoadingUi(bool isPortrait) {
    final barWidth = isPortrait ? 280.0 : 420.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AnimatedLoadingLabel(controller: _dots, pulse: _pulse),
        const SizedBox(height: 16),
        _ProgressBar(width: barWidth, value: _done ? 1 : _progress),
        const SizedBox(height: 10),
        Text(
          '${((_done ? 1 : _progress) * 100).round()}%',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}

/// "loading" text with three dots that pop in one by one, plus a gentle pulse.
class _AnimatedLoadingLabel extends StatelessWidget {
  const _AnimatedLoadingLabel({required this.controller, required this.pulse});

  final AnimationController controller;
  final AnimationController pulse;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, pulse]),
      builder: (context, _) {
        final dotCount = ((controller.value * 4).floor()) % 4; // 0..3
        final scale = 1 + pulse.value * 0.06;
        return Transform.scale(
          scale: scale,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _glowText('loading'),
              SizedBox(
                width: 46,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _glowText('.' * dotCount),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _glowText(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFFFFD54F),
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: 2,
        shadows: [
          Shadow(color: Color(0xFFB8860B), blurRadius: 12, offset: Offset(0, 0)),
          Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
    );
  }
}

/// Rounded progress bar with a soft glow and animated fill.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.width, required this.value});

  final double width;
  final double value;

  @override
  Widget build(BuildContext context) {
    const height = 20.0;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(height),
        border: Border.all(color: Colors.white24, width: 1.5),
      ),
      padding: const EdgeInsets.all(3),
      child: Align(
        alignment: Alignment.centerLeft,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              width: constraints.maxWidth * value.clamp(0.0, 1.0),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFE082), Color(0xFFFFB300), Color(0xFFFF6F00)],
                ),
                borderRadius: BorderRadius.circular(height),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFB300).withValues(alpha: 0.6),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
