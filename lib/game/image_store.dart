import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;

/// Loads and caches decoded [ui.Image]s so the game painter can draw them
/// directly on the canvas without per-frame decoding.
class ImageStore {
  ImageStore._();

  static final ImageStore instance = ImageStore._();

  final Map<String, ui.Image> _cache = {};

  ui.Image? get(String asset) => _cache[asset];

  bool get isEmpty => _cache.isEmpty;

  Future<ui.Image?> load(String asset) async {
    final cached = _cache[asset];
    if (cached != null) return cached;
    try {
      final data = await rootBundle.load(asset);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      final image = frame.image;
      _cache[asset] = image;
      return image;
    } catch (e, st) {
      // Never let a single bad/missing asset crash or stall the game; the
      // painter already handles null images with safe fallbacks.
      debugPrint('ImageStore: failed to load "$asset": $e\n$st');
      return null;
    }
  }

  /// Loads many assets, optionally reporting progress 0→1 after each. Failures
  /// are swallowed so loading always completes.
  Future<void> loadAll(
    List<String> assets, {
    void Function(double progress)? onProgress,
  }) async {
    if (assets.isEmpty) {
      onProgress?.call(1);
      return;
    }
    var done = 0;
    for (final a in assets) {
      await load(a);
      done++;
      onProgress?.call(done / assets.length);
    }
  }
}
