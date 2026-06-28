import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chickbolt/game/assets.dart';
import 'package:chickbolt/game/board_painter.dart';
import 'package:chickbolt/game/game_models.dart';
import 'package:chickbolt/game/image_store.dart';
import 'package:chickbolt/game/knife_game_controller.dart';
import 'package:chickbolt/game/level_config.dart';

Future<void> _renderPreview({
  required String file,
  required int stage,
  required int skinIndex,
  bool shatter = false,
  Color? knifeTint,
}) async {
  final store = ImageStore.instance;
  final level = RunDirector.build(stage);
  final bg = level.location.proceduralSky
      ? null
      : await store.load(level.location.background);
  final tgt = await store.load(level.targetAsset);
  final kn = await store.load(GameAssets.knives[skinIndex]);
  final sp = await store.load(level.spikeAsset);
  final eg = await store.load(GameAssets.goldenEgg);

  final controller = KnifeGameController();
  controller.load(level);
  // Add a handful of stuck knives + an egg to inspect scale and layering.
  controller.stuck
    ..clear()
    ..add(StuckKnife(0))
    ..add(StuckKnife(math.pi / 2))
    ..add(StuckKnife(math.pi))
    ..add(StuckKnife(3 * math.pi / 2))
    ..add(StuckKnife(math.pi / 5));
  if (controller.eggs.isEmpty) controller.eggs.add(GoldenEgg(math.pi * 0.7));
  // Rotate the target so we can confirm eggs stay upright while knives/spikes
  // ride along with the spin.
  controller.targetRotation = 0.7;
  if (shatter) {
    controller.phase = GamePhase.won;
    controller.wonElapsed = 0.32;
  }

  const size = Size(600, 1066);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  BoardPainter(
    controller: controller,
    background: bg,
    target: tgt,
    knife: kn,
    spike: sp,
    egg: eg,
    flipKnife: skinIndex == 0 || skinIndex == 1,
    proceduralSky: level.location.proceduralSky,
    knifeTint: knifeTint,
  ).paint(canvas, size);
  final image =
      await recorder.endRecording().toImage(size.width.toInt(), size.height.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
  // ignore: avoid_print
  print('WROTE $file');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('render board previews', () async {
    Directory('build/preview').createSync(recursive: true);
    await _renderPreview(
      file: 'build/preview/board_hell.png',
      stage: 2,
      skinIndex: 2,
    );
    await _renderPreview(
      file: 'build/preview/board_shatter.png',
      stage: 3,
      skinIndex: 2,
      shatter: true,
    );
    await _renderPreview(
      file: 'build/preview/board_heaven.png',
      stage: RunDirector.totalStages - 1,
      skinIndex: 0,
    );
    // Tinted knife (Royal Crown style — gold modulate) to verify that the
    // skin colour-filter pipeline survived the painter refactor.
    await _renderPreview(
      file: 'build/preview/board_tinted.png',
      stage: 4,
      skinIndex: 2,
      knifeTint: const Color(0xFFFFD54F),
    );
  });
}
