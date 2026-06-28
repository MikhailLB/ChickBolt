import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'game_models.dart';
import 'knife_game_controller.dart';

/// Shared geometry helpers so the painter and the controller agree on where the
/// target sits and how big it is.
class GameGeometry {
  GameGeometry._();

  static Offset center(Size size) => Offset(size.width / 2, size.height * 0.36);

  static double radius(Size size, double scale) => size.width * 0.27 * scale;

  /// Vertical position of the ready / launching knife under the target.
  static double readyY(Size size) => size.height * 0.78;
}

/// Renders the whole battle board: background, the spinning target with its
/// embedded knives / spikes / eggs, the ready & in-flight knife, the win
/// shatter animation and impact particles.
class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.controller,
    required this.background,
    required this.target,
    required this.knife,
    required this.spike,
    required this.egg,
    required this.flipKnife,
    required this.proceduralSky,
    this.knifeTint,
  }) : super(repaint: controller);

  final KnifeGameController controller;
  final ui.Image? background;
  final ui.Image? target;
  final ui.Image? knife;
  final ui.Image? spike;
  final ui.Image? egg;
  final bool flipKnife;
  final bool proceduralSky;

  /// Optional colour mix applied to the knife sprite. Used to render skin
  /// variants without packing extra pixel art per skin.
  final Color? knifeTint;

  /// Cached paint used when drawing the knife — recreated only when the tint
  /// changes between repaints.
  Paint get _knifePaint {
    final p = Paint();
    if (knifeTint != null) {
      p.colorFilter = ColorFilter.mode(knifeTint!, BlendMode.modulate);
    }
    return p;
  }

  // Sprite sizing / placement relative to the target radius.
  // Knives are drawn BEHIND the body: positioned so the blade is buried in the
  // chicken and only the handle sticks out past the silhouette.
  static const double _knifeSize = 1.45;
  static const double _knifeDistance = 0.82;
  // Spikes / eggs stay ON TOP so the hazards and bonuses read clearly.
  static const double _spikeSize = 1.3;
  static const double _spikeDistance = 1.02;
  static const double _eggSize = 0.66;
  static const double _eggDistance = 0.62;

  static const double _shatterDuration = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    final c = controller;
    final center = GameGeometry.center(size);
    final radius = GameGeometry.radius(size, c.level.targetScale);

    if (proceduralSky) {
      _paintHeaven(canvas, size);
    } else {
      _paintBackground(canvas, size);
    }

    final shake = c.shake;
    if (shake > 0) {
      final dx = (math.Random(shake.hashCode).nextDouble() - 0.5) * shake * 9;
      final dy =
          (math.Random(shake.hashCode ^ 7).nextDouble() - 0.5) * shake * 9;
      canvas.save();
      canvas.translate(dx, dy);
    }

    _paintTargetGroup(canvas, radius, center);
    _paintThrowKnife(canvas, size, center, radius);
    _paintParticles(canvas);

    if (shake > 0) canvas.restore();
  }

  void _paintBackground(Canvas canvas, Size size) {
    final bg = background;
    if (bg == null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFF1B1030),
      );
      return;
    }
    final src = Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble());
    final scale = math.max(size.width / bg.width, size.height / bg.height);
    final dw = bg.width * scale;
    final dh = bg.height * scale;
    final dst = Rect.fromLTWH(
      (size.width - dw) / 2,
      (size.height - dh) / 2,
      dw,
      dh,
    );
    canvas.drawImageRect(bg, src, dst, Paint());
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );
  }

  /// Procedural heaven backdrop (no asset): sky gradient, sun glow and clouds.
  void _paintHeaven(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8EC9FF), Color(0xFFBFE3FF), Color(0xFFFFF6D8)],
        ).createShader(rect),
    );
    final sun = Offset(size.width * 0.5, size.height * 0.12);
    canvas.drawCircle(
      sun,
      size.width * 0.22,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF9C4).withValues(alpha: 0.95),
            const Color(0xFFFFF9C4).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: sun, radius: size.width * 0.22)),
    );
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final rng = math.Random(7);
    for (var i = 0; i < 7; i++) {
      final cx = rng.nextDouble() * size.width;
      final cy = size.height * (0.18 + rng.nextDouble() * 0.7);
      final w = size.width * (0.18 + rng.nextDouble() * 0.22);
      _cloud(canvas, Offset(cx, cy), w, cloudPaint);
    }
  }

  void _cloud(Canvas canvas, Offset c, double w, Paint p) {
    final h = w * 0.45;
    canvas.drawOval(Rect.fromCenter(center: c, width: w, height: h), p);
    canvas.drawOval(
      Rect.fromCenter(
          center: c + Offset(-w * 0.28, h * 0.1), width: w * 0.6, height: h * 0.7),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: c + Offset(w * 0.28, h * 0.1), width: w * 0.6, height: h * 0.7),
      p,
    );
  }

  void _paintTargetGroup(Canvas canvas, double radius, Offset center) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(controller.targetRotation);

    final spriteSize = radius * 2.05;

    if (controller.phase == GamePhase.won) {
      // The defeated chicken shatters into flying fragments.
      final progress =
          (controller.wonElapsed / _shatterDuration).clamp(0.0, 1.0);
      _paintShatter(canvas, target, spriteSize, progress);
      canvas.restore();
      return;
    }

    // BEHIND the body: defensive spikes and embedded knives. Their inner parts
    // are buried in the chicken; only the outer tips / handles stick out past
    // the silhouette.
    for (final s in controller.spikes) {
      _radialSprite(
        canvas,
        spike,
        angle: s.relAngle,
        distance: radius * _spikeDistance,
        spriteSize: radius * _spikeSize,
        pointOutward: true,
      );
    }
    final knifePaint = _knifePaint;
    for (final k in controller.stuck) {
      _radialSprite(
        canvas,
        knife,
        angle: k.relAngle,
        distance: radius * _knifeDistance,
        spriteSize: radius * _knifeSize,
        pointOutward: false,
        flip: flipKnife,
        paint: knifePaint,
      );
    }

    final pulse = 1 + controller.hitPulse * 0.05;
    _centeredSprite(canvas, target, spriteSize * pulse);

    canvas.restore();

    // Golden eggs ride along with the spin but always stay upright, drawn on
    // top in screen space so they read clearly.
    final rotation = controller.targetRotation;
    for (final e in controller.eggs) {
      if (e.collected) continue;
      _eggSprite(canvas, center, radius, e.relAngle + rotation);
    }
  }

  /// Breaks the target sprite into an N×N grid of fragments flying outward.
  void _paintShatter(
    Canvas canvas,
    ui.Image? img,
    double sizePx,
    double progress,
  ) {
    if (img == null || progress >= 1) return;
    const n = 4;
    final half = sizePx / 2;
    final cell = sizePx / n;
    final srcCellW = img.width / n;
    final srcCellH = img.height / n;

    final bounds = Rect.fromCircle(center: Offset.zero, radius: sizePx * 2);
    canvas.saveLayer(
      bounds,
      Paint()..color = Colors.white.withValues(alpha: (1 - progress)),
    );
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final localCenter =
            Offset(-half + (i + 0.5) * cell, -half + (j + 0.5) * cell);
        var dir = localCenter.distance == 0
            ? const Offset(0, -1)
            : localCenter / localCenter.distance;
        final seed = i * 31 + j * 7;
        final rng = math.Random(seed);
        final spread = 0.6 + rng.nextDouble() * 0.7;
        final offset = dir * (progress * sizePx * spread) +
            Offset(0, progress * progress * sizePx * 0.5); // gravity
        final rot = (rng.nextDouble() - 0.5) * progress * 5;

        final src = Rect.fromLTWH(
          i * srcCellW,
          j * srcCellH,
          srcCellW,
          srcCellH,
        );
        canvas.save();
        canvas.translate(localCenter.dx + offset.dx, localCenter.dy + offset.dy);
        canvas.rotate(rot);
        final dst = Rect.fromCenter(
          center: Offset.zero,
          width: cell * 1.02,
          height: cell * 1.02,
        );
        canvas.drawImageRect(img, src, dst, Paint());
        canvas.restore();
      }
    }
    canvas.restore();
  }

  void _centeredSprite(Canvas canvas, ui.Image? img, double sizePx) {
    if (img == null) return;
    final src =
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    final dst =
        Rect.fromCenter(center: Offset.zero, width: sizePx, height: sizePx);
    canvas.drawImageRect(img, src, dst, Paint());
  }

  void _radialSprite(
    Canvas canvas,
    ui.Image? img, {
    required double angle,
    required double distance,
    required double spriteSize,
    required bool pointOutward,
    bool flip = false,
    Paint? paint,
  }) {
    if (img == null) return;
    final pos = Offset(math.cos(angle), math.sin(angle)) * distance;
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    final rot = pointOutward ? angle + math.pi / 2 : angle - math.pi / 2;
    canvas.rotate(rot);
    if (flip) canvas.rotate(math.pi);
    final src =
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    final dst = Rect.fromCenter(
        center: Offset.zero, width: spriteSize, height: spriteSize);
    canvas.drawImageRect(img, src, dst, paint ?? Paint());
    canvas.restore();
  }

  /// Egg with a golden glow halo. Positioned on the chicken (orbits with the
  /// spin via [screenAngle]) but always drawn perfectly upright.
  void _eggSprite(
    Canvas canvas,
    Offset center,
    double radius,
    double screenAngle,
  ) {
    final pos = center +
        Offset(math.cos(screenAngle), math.sin(screenAngle)) *
            (radius * _eggDistance);
    final sizePx = radius * _eggSize;
    // Glow.
    canvas.drawCircle(
      pos,
      sizePx * 0.62,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF59D).withValues(alpha: 0.9),
            const Color(0xFFFFF59D).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: pos, radius: sizePx * 0.62)),
    );
    final img = egg;
    if (img == null) return;
    final src =
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    final dst = Rect.fromCenter(center: pos, width: sizePx, height: sizePx);
    canvas.drawImageRect(img, src, dst, Paint());
  }

  /// Draws either the in-flight knife or, when idle, the next "ready" knife
  /// parked beneath the target (Knife Hit style).
  void _paintThrowKnife(
    Canvas canvas,
    Size size,
    Offset center,
    double radius,
  ) {
    if (knife == null) return;
    final progress = controller.flyingProgress;
    final spriteSize = radius * _knifeSize;
    final readyY = GameGeometry.readyY(size);
    // Land exactly where the stuck knife will appear so it visibly reaches the
    // chicken instead of stopping short.
    final endY = center.dy + radius * _knifeDistance;

    double y;
    if (progress != null) {
      y = ui.lerpDouble(readyY, endY, progress.clamp(0, 1))!;
    } else {
      // Show the ready knife only while there are knives left to throw.
      final canShow = controller.knivesRemaining > 0 &&
          (controller.phase == GamePhase.playing ||
              controller.phase == GamePhase.intro);
      if (!canShow) return;
      y = readyY;
    }

    canvas.save();
    canvas.translate(center.dx, y);
    if (flipKnife) canvas.rotate(math.pi);
    final src = Rect.fromLTWH(
      0,
      0,
      knife!.width.toDouble(),
      knife!.height.toDouble(),
    );
    final dst = Rect.fromCenter(
        center: Offset.zero, width: spriteSize, height: spriteSize);
    canvas.drawImageRect(knife!, src, dst, _knifePaint);
    canvas.restore();
  }

  void _paintParticles(Canvas canvas) {
    if (controller.particles.isEmpty) return;
    final paint = Paint();
    for (final Particle p in controller.particles) {
      paint.color =
          Color(p.color).withValues(alpha: (p.life * 1.6).clamp(0.0, 1.0));
      canvas.drawRect(
        Rect.fromCenter(center: p.position, width: p.size, height: p.size),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}
