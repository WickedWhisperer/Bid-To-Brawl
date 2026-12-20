import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:material_ui/material_ui.dart';

class ArenaBackground extends PositionComponent {
  ArenaBackground({
    required this.backgroundId,
    this.animSpeed = 1,
    this.tintOverlayColor,
  }) : super(size: Vector2(1280, 720));

  String backgroundId;
  double animSpeed;
  Color? tintOverlayColor;

  double _time = 0;
  double _flash = 0;
  final Set<String> _loadingKeys = {};
  final List<Vector2> _motes = List.generate(
    18,
    (i) => Vector2((i * 173.0) % 1280, (i * 97.0) % 720),
  );

  String get _imageKey => 'backgrounds/$backgroundId.png';

  void setBiome(String newBackgroundId, {Color? tintOverlayColor}) {
    backgroundId = newBackgroundId;
    this.tintOverlayColor = tintOverlayColor;
    _ensureLoaded(_imageKey);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _ensureLoaded(_imageKey);
  }

  void _ensureLoaded(String key) {
    if (Flame.images.containsKey(key) || _loadingKeys.contains(key)) {
      return;
    }
    _loadingKeys.add(key);
    unawaited(
      Flame.images
          .load(key)
          .then(
            (_) => _loadingKeys.remove(key),
            onError: (_) => _loadingKeys.remove(key),
          ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    final step = dt * animSpeed.clamp(0.5, 4.0);
    _time += step;
    for (var i = 0; i < _motes.length; i++) {
      _motes[i].x = (_motes[i].x + step * (8 + i % 8)) % 1280;
      _motes[i].y -= step * (6 + i % 5);
      if (_motes[i].y < 0) {
        _motes[i].y = 720;
      }
    }
    if (backgroundId == 'storm_sanctum') {
      final cycle = _time % 9.0;
      _flash = cycle > 8.65 ? (1.0 - (cycle - 8.65) / 0.35) * 0.11 : 0.0;
    } else {
      _flash = 0.0;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final bounds = Rect.fromLTWH(0, 0, size.x, size.y);
    final key = _imageKey.startsWith('assets/images/')
        ? _imageKey.substring(14)
        : _imageKey;

    if (Flame.images.containsKey(key)) {
      final image = Flame.images.fromCache(key);
      final scale = math.max(size.x / image.width, size.y / image.height);
      final w = image.width * scale;
      final h = image.height * scale;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH((size.x - w) / 2, (size.y - h) / 2, w, h),
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      _ensureLoaded(key);
      _paintAtmosphericFallback(canvas, bounds);
    }

    if (tintOverlayColor case final color?) {
      canvas.drawRect(bounds, Paint()..color = color.withValues(alpha: 0.10));
    }

    // Subtle biome-matched drifting motes (pollen, canyon embers, storm sparks)
    final storm = backgroundId == 'storm_sanctum';
    final dusk = backgroundId == 'dusk_canyon';
    final moteColor = storm
        ? const Color(0xFFC095FF)
        : dusk
        ? const Color(0xFFFFC166)
        : const Color(0xFFFFEB99);
    for (var i = 0; i < _motes.length; i++) {
      final p = _motes[i];
      final twinkle = 0.35 + 0.40 * math.sin(_time * 2.2 + i * 1.3);
      canvas.drawCircle(
        Offset(p.x, p.y),
        1.8 + (i % 3) * 0.9,
        Paint()..color = moteColor.withValues(alpha: twinkle * 0.55),
      );
    }

    // Gentle bottom gradient so the combat skill tray reads cleanly
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 500),
          const Offset(0, 720),
          const [Color(0x0009101F), Color(0x8809101F)],
        ),
    );

    if (_flash > 0) {
      canvas.drawRect(
        bounds,
        Paint()..color = const Color(0xFFE0D8FF).withValues(alpha: _flash),
      );
    }
  }

  // Clean placeholder only during an async load miss — no bulky rocks or blobs.
  void _paintAtmosphericFallback(Canvas c, Rect r) {
    final storm = backgroundId == 'storm_sanctum';
    final dusk = backgroundId == 'dusk_canyon';
    final top = storm
        ? const Color(0xFF1A1F42)
        : dusk
        ? const Color(0xFFCF7E6A)
        : const Color(0xFF5FAFD6);
    final mid = storm
        ? const Color(0xFF343159)
        : dusk
        ? const Color(0xFF8C5D7A)
        : const Color(0xFF9ACBD4);
    final floor = storm
        ? const Color(0xFF282540)
        : dusk
        ? const Color(0xFF6E504B)
        : const Color(0xFF4F7A5D);
    c.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(0, 720),
          [top, mid, floor],
          const [0.0, 0.58, 1.0],
        ),
    );
  }
}
