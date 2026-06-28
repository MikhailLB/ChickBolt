import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../game/assets.dart';
import '../game/board_painter.dart';
import '../game/chicken_dialogue.dart';
import '../game/game_session.dart';
import '../game/image_store.dart';
import '../game/knife_game_controller.dart';
import '../game/level_config.dart';
import '../game/sfx.dart';
import '../game/skin_catalog.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final KnifeGameController controller = KnifeGameController();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  int _stage = 0;
  bool _winHandled = false;
  bool _deadHandled = false;
  bool _victory = false;
  KnifeSkin? _pendingDrop;

  /// Currently displayed chicken speech bubble. `null` hides the bubble.
  ChickenLine? _bubble;

  /// Index of the next intro line to play for the active boss script.
  int _bossIntroStep = 0;
  Timer? _bubbleTimer;
  Timer? _bossIntroTimer;

  GameSession get session => GameSession.instance;

  @override
  void initState() {
    super.initState();
    controller.onEggCollected = _onEggCollected;
    controller.onHit = _onKnifeHit;
    _loadStage(0);
    controller.addListener(_onTick);
    _ticker = createTicker(_onFrame)..start();
  }

  /// Plays the hit sound, gives a short haptic bump, and (for bosses) shows
  /// the occasional taunt bubble.
  void _onKnifeHit() {
    Sfx.instance.knifeHit();
    HapticFeedback.heavyImpact();
    final level = controller.level;
    if (level.isBoss) {
      final taunt = ChickenChatter.bossTaunt(level, controller.knivesLanded);
      if (taunt != null) _showBubble(taunt, duration: const Duration(seconds: 2));
    }
  }

  void _loadStage(int stage) {
    _stage = stage;
    _winHandled = false;
    _deadHandled = false;
    controller.load(RunDirector.build(stage));

    // Reset speech UI for the new opponent.
    _bubbleTimer?.cancel();
    _bossIntroTimer?.cancel();
    setState(() => _bubble = null);
    _bossIntroStep = 0;
    _scheduleEntryDialogue();
  }

  /// Picks the first line for the freshly loaded level.
  ///
  /// Regular enemies say one short greeting that fades after ~3 seconds.
  /// Bosses speak a scripted 3-line intro, one line at a time, every ~2.4 s.
  void _scheduleEntryDialogue() {
    final level = controller.level;
    if (level.isBoss) {
      final lines = ChickenChatter.bossIntro(level);
      if (lines.isEmpty) return;
      _showBubble(lines.first, duration: const Duration(seconds: 3));
      _bossIntroStep = 1;
      _bossIntroTimer = Timer.periodic(const Duration(milliseconds: 2400), (t) {
        if (!mounted || _bossIntroStep >= lines.length) {
          t.cancel();
          return;
        }
        _showBubble(lines[_bossIntroStep],
            duration: const Duration(seconds: 3));
        _bossIntroStep++;
        if (_bossIntroStep >= lines.length) t.cancel();
      });
    } else {
      final greeting = ChickenChatter.greetingFor(level);
      if (greeting != null) {
        _showBubble(greeting, duration: const Duration(milliseconds: 2600));
      }
    }
  }

  void _showBubble(ChickenLine line, {required Duration duration}) {
    _bubbleTimer?.cancel();
    if (!mounted) return;
    setState(() => _bubble = line);
    _bubbleTimer = Timer(duration, () {
      if (!mounted) return;
      setState(() => _bubble = null);
    });
  }

  void _onEggCollected(int coins) {
    session.addCoins(coins);
    session.addScore(50);
  }

  void _onFrame(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    controller.update(dt.clamp(0.0, 0.05));
  }

  void _onTick() {
    if (controller.phase == GamePhase.won && !_winHandled) {
      _winHandled = true;
      _awardClearScore();

      // Bosses can drop a unique skin reward.
      final level = controller.level;
      KnifeSkin? dropped;
      if (level.isBoss) {
        dropped = session.grantBossDrop(level.location.name);
      }

      final isFinal = _stage >= RunDirector.totalStages - 1;
      if (isFinal) {
        session.grantVictoryReward();
        setState(() {
          _pendingDrop = dropped;
          _victory = true;
        });
      } else if (dropped != null) {
        // Pause progression until the player closes the drop dialog.
        setState(() => _pendingDrop = dropped);
      } else {
        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted) setState(() => _loadStage(_stage + 1));
        });
      }
    }
    if (controller.phase == GamePhase.dead && !_deadHandled) {
      _deadHandled = true;
      if (mounted) setState(() {});
    }
  }

  void _dismissDrop() {
    final wasFinal = _victory;
    setState(() => _pendingDrop = null);
    if (!wasFinal) {
      // Advance to the next stage once the drop has been acknowledged.
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) setState(() => _loadStage(_stage + 1));
      });
    }
  }

  void _awardClearScore() {
    final level = controller.level;
    final mult = level.locationIndex + 1;
    session.addScore((level.isBoss ? 500 : 100) * mult);
  }

  void _restartRun() {
    session.startRun();
    setState(() {
      _victory = false;
      _loadStage(0);
    });
  }

  void _exitToMenu() => Navigator.of(context).pop();

  @override
  void dispose() {
    _ticker.dispose();
    _bubbleTimer?.cancel();
    _bossIntroTimer?.cancel();
    controller.removeListener(_onTick);
    controller.dispose();
    super.dispose();
  }

  /// Karambit skin sprites (baseIndex 0 and 1) face the wrong way for the
  /// throwing animation and need to be flipped 180°.
  bool _flipForBase(int baseIndex) => baseIndex == 0 || baseIndex == 1;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    controller.setGeometry(
      GameGeometry.center(size),
      GameGeometry.radius(size, controller.level.targetScale),
    );

    final store = ImageStore.instance;
    final level = controller.level;
    final equipped = session.equippedSkin;
    final skinAsset = equipped.baseAsset;
    final skinFlip = _flipForBase(equipped.baseIndex);

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => controller.throwKnife(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: BoardPainter(
                controller: controller,
                background: store.get(level.location.background),
                target: store.get(level.targetAsset),
                knife: store.get(skinAsset),
                spike: store.get(level.spikeAsset),
                egg: store.get(GameAssets.goldenEgg),
                flipKnife: skinFlip,
                proceduralSky: level.location.proceduralSky,
                knifeTint: equipped.tint,
              ),
            ),
            AnimatedBuilder(
              animation: controller,
              builder: (context, _) => _buildHud(context, skinAsset, skinFlip),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHud(BuildContext context, String skin, bool flipKnife) {
    final level = controller.level;
    return SafeArea(
      child: Stack(
        children: [
          // Top bar.
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RoundIconButton(icon: Icons.arrow_back, onTap: _exitToMenu),
                const Spacer(),
                _LevelBadge(level: level),
                const Spacer(),
                _scoreCoins(),
              ],
            ),
          ),

          if (level.isBoss)
            Positioned(
              top: 78,
              left: 40,
              right: 40,
              child: _BossBar(
                value: controller.knivesRemaining / controller.knivesToWin,
              ),
            ),

          // Chicken speech bubble — anchored just above the chicken.
          if (_bubble != null)
            Positioned(
              left: 24,
              right: 24,
              top: level.isBoss ? 110 : 78,
              child: _ChickenBubble(
                speaker: level.isBoss
                    ? ChickenChatter.bossNameFor(level)
                    : null,
                line: _bubble!,
              ),
            ),

          if (controller.phase == GamePhase.intro)
            const Align(
              alignment: Alignment(0, 0.62),
              child: _TapHint(),
            ),

          // Clear "knives left to kill this chicken" counter.
          Positioned(
            left: 0,
            right: 0,
            bottom: 20,
            child: Center(
              child: _KnifeCounter(
                skin: skin,
                remaining: controller.knivesRemaining,
                total: controller.knivesToWin,
                flip: flipKnife,
              ),
            ),
          ),

          if (_pendingDrop != null)
            _BossDropOverlay(
              skin: _pendingDrop!,
              defeatLine: ChickenChatter.defeatLineFor(level),
              onContinue: _dismissDrop,
            )
          else if (_victory)
            _victoryOverlay()
          else if (controller.phase == GamePhase.dead)
            _deathOverlay(),
        ],
      ),
    );
  }

  Widget _scoreCoins() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _chip(
          icon: Icons.star,
          iconColor: const Color(0xFFFFD54F),
          text: '${session.runScore}',
        ),
        const SizedBox(height: 6),
        _chip(
          image: GameAssets.goldenEgg,
          text: '${session.coins}',
        ),
      ],
    );
  }

  Widget _chip({
    IconData? icon,
    Color? iconColor,
    String? image,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, color: iconColor, size: 16),
          if (image != null) Image.asset(image, width: 16, height: 16),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _deathOverlay() {
    return _OverlayCard(
      accent: const Color(0xFFE53935),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ColorFiltered(
            colorFilter: const ColorFilter.mode(
              Color(0x99B71C1C),
              BlendMode.modulate,
            ),
            child: Image.asset(
              controller.level.targetAsset,
              width: 96,
              height: 96,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'YOU DIED',
            style: TextStyle(
              color: Color(0xFFFF5252),
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
          Text(
            controller.deathReason,
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(height: 16),
          _scoreBlock(),
          const SizedBox(height: 22),
          _MenuButton(
            label: 'RESTART',
            color: const Color(0xFFFF6F00),
            icon: Icons.refresh,
            onTap: _restartRun,
          ),
          const SizedBox(height: 12),
          _MenuButton(
            label: 'MENU',
            color: const Color(0xFF37474F),
            icon: Icons.home_rounded,
            onTap: _exitToMenu,
          ),
        ],
      ),
    );
  }

  Widget _scoreBlock() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          const Text(
            'SCORE',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
              letterSpacing: 2,
            ),
          ),
          Text(
            '${session.runScore}',
            style: const TextStyle(
              color: Color(0xFFFFD54F),
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _victoryOverlay() {
    return _OverlayCard(
      accent: const Color(0xFFFFC107),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(GameAssets.holyChicken, width: 110, height: 110),
          const Text(
            'HEAVEN REACHED!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFFFFE082),
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'You cleared every chicken!',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(height: 16),
          _rewardLine(Icons.star, const Color(0xFFFFD54F), '999999 points'),
          const SizedBox(height: 8),
          _rewardLineImg(GameAssets.goldenEgg, '+100000 golden eggs'),
          const SizedBox(height: 22),
          _MenuButton(
            label: 'PLAY AGAIN',
            color: const Color(0xFFFF6F00),
            icon: Icons.replay,
            onTap: _restartRun,
          ),
          const SizedBox(height: 12),
          _MenuButton(
            label: 'MENU',
            color: const Color(0xFF37474F),
            icon: Icons.home_rounded,
            onTap: _exitToMenu,
          ),
        ],
      ),
    );
  }

  Widget _rewardLine(IconData icon, Color color, String text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _rewardLineImg(String image, String text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(image, width: 22, height: 22),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// HUD widgets
// ---------------------------------------------------------------------------

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});
  final LevelConfig level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Text(
            level.location.name,
            style: TextStyle(
              color: level.isBoss ? const Color(0xFFFF8A80) : Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          Text(
            level.roundLabel,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _BossBar extends StatelessWidget {
  const _BossBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 16,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      padding: const EdgeInsets.all(2),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated scale-in card used for the death / victory overlays.
class _OverlayCard extends StatelessWidget {
  const _OverlayCard({required this.accent, required this.child});
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.66),
      alignment: Alignment.center,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.85, end: 1),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 36),
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 26),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF241636), Color(0xFF160C26)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: accent.withValues(alpha: 0.7), width: 2),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.35),
                blurRadius: 30,
                spreadRadius: 2,
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Bottom counter that clearly shows how many knives are left to kill the
/// current chicken: a big number plus a row of remaining knife pips.
class _KnifeCounter extends StatelessWidget {
  const _KnifeCounter({
    required this.skin,
    required this.remaining,
    required this.total,
    required this.flip,
  });

  final String skin;
  final int remaining;
  final int total;
  final bool flip;

  @override
  Widget build(BuildContext context) {
    final pips = math.min(total, 12);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 2,
          children: List.generate(pips, (i) {
            final used = i >= remaining;
            Widget img = Opacity(
              opacity: used ? 0.18 : 1,
              child: Image.asset(skin, width: 18, height: 30),
            );
            if (flip) img = Transform.rotate(angle: math.pi, child: img);
            return img;
          }),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.gps_fixed, color: Color(0xFFFFD54F), size: 16),
              const SizedBox(width: 6),
              Text(
                '$remaining knives left',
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
    );
  }
}

class _TapHint extends StatefulWidget {
  const _TapHint();

  @override
  State<_TapHint> createState() => _TapHintState();
}

class _TapHintState extends State<_TapHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.4, end: 1.0).animate(_c),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.touch_app, color: Colors.white, size: 40),
          SizedBox(height: 6),
          Text(
            'tap to throw a knife',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black, blurRadius: 8)],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.4),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    );
  }
}

/// Modal shown right after a boss is defeated, announcing the new skin drop.
class _BossDropOverlay extends StatelessWidget {
  const _BossDropOverlay({
    required this.skin,
    required this.onContinue,
    this.defeatLine,
  });
  final KnifeSkin skin;
  final ChickenLine? defeatLine;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final accent = skin.rarity.accent;
    return _OverlayCard(
      accent: accent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (defeatLine != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white24),
              ),
              child: Text(
                '"${defeatLine!.text}"',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
          const Text(
            'BOSS DROP',
            style: TextStyle(
              color: Color(0xFFFFE082),
              fontSize: 14,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 130,
            height: 130,
            child: ColorFiltered(
              colorFilter: skin.tint != null
                  ? ColorFilter.mode(skin.tint!, BlendMode.modulate)
                  : const ColorFilter.mode(Colors.white, BlendMode.dst),
              child: Image.asset(skin.baseAsset, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            skin.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: accent.withValues(alpha: 0.7)),
            ),
            child: Text(
              skin.rarity.label,
              style: TextStyle(
                color: accent,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              skin.flavor,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _MenuButton(
            label: 'CONTINUE',
            color: const Color(0xFFFF6F00),
            icon: Icons.arrow_forward_rounded,
            onTap: onContinue,
          ),
        ],
      ),
    );
  }
}

/// Speech bubble used to show chicken lines (regular greetings + boss intros).
///
/// Fades in/out via [AnimatedSwitcher] so a new line gracefully replaces the
/// previous one. The optional [speaker] line is shown as a small title above
/// the body — used for boss names like "The Hen Queen".
class _ChickenBubble extends StatelessWidget {
  const _ChickenBubble({required this.line, this.speaker});

  final ChickenLine line;
  final String? speaker;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.85, end: 1).animate(anim),
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey(line.text),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFFB300), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (speaker != null) ...[
              Text(
                speaker!.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFB85C00),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              line.text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF1A1A2E),
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
  });
  final String label;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon ?? Icons.play_arrow, size: 20),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 6,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
