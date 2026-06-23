import 'package:audioplayers/audioplayers.dart';

/// Tiny sound-effects helper. Uses a small pool of players so rapid knife hits
/// can overlap without cutting each other off.
class Sfx {
  Sfx._();

  static final Sfx instance = Sfx._();

  static const String _knifeHit = 'music/knife_sound.mp3';

  final List<AudioPlayer> _pool =
      List.generate(3, (_) => AudioPlayer()..setReleaseMode(ReleaseMode.stop));
  int _next = 0;
  bool _enabled = true;

  set enabled(bool value) => _enabled = value;

  /// Optional warm-up so the very first hit is not delayed by decoding.
  Future<void> warmUp() async {
    try {
      await _pool.first.setSource(AssetSource(_knifeHit));
    } catch (_) {
      // Ignore — audio is non-critical.
    }
  }

  void knifeHit() {
    if (!_enabled) return;
    final player = _pool[_next];
    _next = (_next + 1) % _pool.length;
    // Fire and forget; never let audio errors crash gameplay.
    player.stop().then((_) {
      player.play(AssetSource(_knifeHit));
    }).catchError((_) {});
  }
}
