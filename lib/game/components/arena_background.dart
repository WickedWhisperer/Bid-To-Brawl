import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:material_ui/material_ui.dart';

/// Full-bleed storybook arena with a painted fallback when no art is cached.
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
  final List<Vector2> _motes = List.generate(
    18,
    (i) => Vector2((i * 173.0) % 1280, (i * 97.0) % 720),
  );
  String get _imageKey => 'backgrounds/$backgroundId.png';

  void setBiome(String newBackgroundId, {Color? tintOverlayColor}) {
    backgroundId = newBackgroundId;
    this.tintOverlayColor = tintOverlayColor;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final step = dt * animSpeed.clamp(.5, 4);
    _time += step;
    for (var i = 0; i < _motes.length; i++) {
      _motes[i].x = (_motes[i].x + step * (8 + i % 8)) % 1280;
      _motes[i].y = _motes[i].y - step * (5 + i % 5);
      if (_motes[i].y < 0) {
        _motes[i].y = 720;
      }
    }
    if (backgroundId == 'storm_sanctum') {
      final cycle = _time % 8;
      _flash = cycle > 7.65 ? (1 - (cycle - 7.65) / .35) * .12 : 0;
    } else {
      _flash = 0;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final bounds = Rect.fromLTWH(0, 0, size.x, size.y);
    final key = _imageKey.startsWith('assets/images/')
        ? _imageKey.substring(14)
        : _imageKey;
    try {
      if (Flame.images.containsKey(key)) {
        final image = Flame.images.fromCache(key);
        final scale = math.max(size.x / image.width, size.y / image.height);
        final w = image.width * scale;
        final h = image.height * scale;
        canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          Rect.fromLTWH((size.x - w) / 2, (size.y - h) / 2, w, h),
          Paint(),
        );
      } else {
        _paintFallback(canvas, bounds);
      }
    } on Object catch (_) {
      _paintFallback(canvas, bounds);
    }
    if (tintOverlayColor case final color?) {
      canvas.drawRect(bounds, Paint()..color = color.withValues(alpha: .11));
    }
  }

  void _paintFallback(Canvas c, Rect r) {
    final storm = backgroundId == 'storm_sanctum';
    final dusk = backgroundId == 'dusk_canyon';
    final top = storm
        ? const Color(0xff202449)
        : dusk
        ? const Color(0xffe99c86)
        : const Color(0xff70b8d5);
    final bottom = storm
        ? const Color(0xff414066)
        : dusk
        ? const Color(0xff8d6687)
        : const Color(0xffc3d9bb);
    c.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 720), [
          top,
          bottom,
        ]),
    );
    final cloud = Paint()
      ..color = (storm ? const Color(0xff53516d) : Colors.white).withValues(
        alpha: .32,
      );
    for (var i = 0; i < 6; i++) {
      final x = (i * 247.0 + math.sin(_time * .12 + i) * 22) % 1400 - 60;
      c.drawOval(Rect.fromLTWH(x, 70 + i % 3 * 40, 145, 24), cloud);
    }
    final distant = Paint()
      ..color = storm
          ? const Color(0xff302f50)
          : dusk
          ? const Color(0xffa47c78)
          : const Color(0xff74928c);
    final path = Path()..moveTo(0, 430);
    for (var i = 0; i <= 8; i++) {
      final x = i * 160.0;
      path.lineTo(x, 360 + (i.isEven ? 30 : 0));
      path.lineTo(x + 80, 440);
    }
    path.lineTo(1280, 520);
    path.lineTo(0, 520);
    path.close();
    c.drawPath(path, distant);
    final deck = Path()
      ..moveTo(180, 505)
      ..lineTo(1100, 505)
      ..lineTo(1240, 610)
      ..lineTo(40, 610)
      ..close();
    c.drawPath(
      deck,
      Paint()
        ..color = storm
            ? const Color(0xff48435d)
            : dusk
            ? const Color(0xffbf9879)
            : const Color(0xff728b72),
    );
    c.drawPath(
      deck,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = storm ? const Color(0xff8275ac) : const Color(0xff4e695f),
    );
    final rock = Paint()..color = const Color(0xff202838);
    c.drawOval(const Rect.fromLTWH(-60, 585, 430, 220), rock);
    c.drawOval(const Rect.fromLTWH(930, 590, 430, 210), rock);
    final mote = Paint()
      ..color =
          (storm
                  ? const Color(0xffc095ff)
                  : dusk
                  ? const Color(0xffffba68)
                  : const Color(0xffffdf86))
              .withValues(alpha: .55);
    for (final p in _motes) {
      c.drawCircle(Offset(p.x, p.y), 2.2, mote);
    }
    if (_flash > 0) {
      c.drawRect(
        r,
        Paint()..color = const Color(0xffd7d9ff).withValues(alpha: _flash),
      );
    }
  }
}
