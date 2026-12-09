import 'dart:math' show Random, max, min;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Rect, VoidCallback;

import 'sfx.dart';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/game.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart' show FontWeight, TextStyle;

import '../../domain/battle.dart';

const _white = Color(0xFFFFFFFF);
const _red = Color(0xFFFF5252);
const _amber = Color(0xFFFFC107);
const _green = Color(0xFF66BB6A);
const _purple = Color(0xFFB388FF);
const _blue = Color(0xFF64B5F6);
const _grey = Color(0xFFBDBDBD);

/// One fighter drawn as a rounded box with a name and an HP bar.
/// One fighter: its artwork, a soft shadow, a name and an HP bar.
class FighterSprite extends PositionComponent {
  FighterSprite({
    required this.art,
    required this.name,
    required this.maxHp,
    required this.hp,
    required this.faceLeft,
  }) : super(size: Vector2.all(80), anchor: Anchor.center);

  final Sprite art;
  final String name;
  final int maxHp;
  final bool faceLeft;
  int hp;

  final Paint _paint = Paint();
  final Random _random = Random();
  late final SpriteComponent _picture;
  Effect? _bob;

  bool get isAlive => hp > 0;

  void takeDamage(int amount) {
    hp = max(0, hp - amount);
    _refreshLook();
  }

  void heal(int amount) => hp = min(maxHp, hp + amount);

  /// A knocked-out fighter fades and stops bobbing.
  void _refreshLook() {
    if (!isAlive) {
      _picture.opacity = 0.3;
      _bob?.pause();
    }
  }

  @override
  Future<void> onLoad() async {
    _picture = SpriteComponent(sprite: art, size: size);
    if (faceLeft) _picture.flipHorizontallyAroundCenter();
    await add(_picture);

    // A gentle idle bob, with a random speed so fighters don't move in sync.
    _bob = MoveEffect.by(
      Vector2(0, -3),
      EffectController(
        duration: 0.7 + _random.nextDouble() * 0.5,
        alternate: true,
        infinite: true,
      ),
    );
    _picture.add(_bob!);

    add(
      TextComponent(
        text: name,
        anchor: Anchor.bottomCenter,
        position: Vector2(width / 2, -2),
        textRenderer: TextPaint(
          style: const TextStyle(color: _white, fontSize: 12),
        ),
      ),
    );
    _refreshLook();
  }

  @override
  void render(Canvas canvas) {
    // Soft shadow under the feet.
    _paint.color = const Color(0x55000000);
    canvas.drawOval(
      Rect.fromLTWH(width * 0.15, height - 6, width * 0.7, 10),
      _paint,
    );

    // HP bar under the picture.
    final fraction = hp <= 0 ? 0.0 : hp / maxHp;
    _paint.color = const Color(0xFF333333);
    canvas.drawRect(Rect.fromLTWH(0, height + 6, width, 6), _paint);
    _paint.color = fraction <= 0.25
        ? _red
        : (fraction <= 0.5 ? _amber : _green);
    canvas.drawRect(Rect.fromLTWH(0, height + 6, width * fraction, 6), _paint);
  }
}

/// Plays a round's events one at a time, starting from the HP in [before].
class BattleArena extends FlameGame {
  BattleArena({
    required this.before,
    required this.events,
    required this.onFinished,
  });

  final BattleState before;
  final List<BattleEvent> events;
  final VoidCallback onFinished;

  final List<List<FighterSprite>> _sprites = [[], []];
  int _nextEvent = 0;
  double _wait = 0.5; // short pause before the first event
  bool _finished = false;

  @override
  Color backgroundColor() => const Color(0xFF14141F);

  /// Draw an original monster-battler arena with a rift, grandstands and
  /// perspective floor markings. All details are painted, so no extra assets
  /// or gameplay dependencies are needed.
  @override
  void render(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final centerX = w / 2;
    final floorY = h * 0.78;

    // Distant atmospheric glow behind the fighters.
    final skyGlow = Paint()..color = const Color(0x182B4D8A);
    canvas.drawCircle(Offset(centerX, h * 0.34), w * 0.43, skyGlow);
    final riftGlow = Paint()..color = const Color(0x183F8CFF);
    canvas.drawCircle(Offset(centerX, h * 0.34), w * 0.19, riftGlow);

    // A luminous arena gate gives the stage a clear focal point.
    final outerGate = Paint()
      ..color = const Color(0x665A65C9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final innerGate = Paint()
      ..color = const Color(0x5579D9FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, h * 0.36),
        width: w * 0.31,
        height: h * 0.47,
      ),
      outerGate,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, h * 0.36),
        width: w * 0.25,
        height: h * 0.40,
      ),
      innerGate,
    );

    // Grandstand silhouettes and vertical light columns.
    final standPaint = Paint()..color = const Color(0xFF20243A);
    final standEdge = Paint()..color = const Color(0xFF343B5B);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.55, w * 0.13, h * 0.21), standPaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.87, h * 0.55, w * 0.13, h * 0.21), standPaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.08, h * 0.15, 5, h * 0.55), standEdge);
    canvas.drawRect(Rect.fromLTWH(w * 0.92, h * 0.15, 5, h * 0.55), standEdge);

    final leftLight = Paint()..color = const Color(0x3342B8FF);
    final rightLight = Paint()..color = const Color(0x33FF7043);
    canvas.drawCircle(Offset(w * 0.08, h * 0.2), 18, leftLight);
    canvas.drawCircle(Offset(w * 0.92, h * 0.2), 18, rightLight);

    // Raised combat platform with team-colored halves.
    final floorGlow = Paint()..color = const Color(0x223F8CFF);
    canvas.drawRect(
      Rect.fromLTWH(0, floorY - 3, w, h - floorY + 3),
      floorGlow,
    );
    final leftFloor = Paint()..color = const Color(0x2242B8FF);
    final rightFloor = Paint()..color = const Color(0x22FF7043);
    canvas.drawRect(
      Rect.fromLTWH(0, floorY, centerX, h - floorY),
      leftFloor,
    );
    canvas.drawRect(
      Rect.fromLTWH(centerX, floorY, centerX, h - floorY),
      rightFloor,
    );

    final platformEdge = Paint()
      ..color = const Color(0x886E75A8)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(0, floorY), Offset(w, floorY), platformEdge);

    // Perspective seams lead the eye toward the centre of the arena.
    final floorLines = Paint()
      ..color = const Color(0x335D6A9B)
      ..strokeWidth = 1;
    for (var i = -2; i <= 2; i++) {
      final x = centerX + i * w * 0.19;
      canvas.drawLine(
        Offset(centerX + i * w * 0.035, floorY),
        Offset(x, h),
        floorLines,
      );
    }
    for (var i = 1; i <= 3; i++) {
      final y = floorY + (h - floorY) * i / 4;
      canvas.drawLine(Offset(0, y), Offset(w, y), floorLines);
    }

    // Subtle team staging circles sit beneath each monster.
    final leftRing = Paint()
      ..color = const Color(0x6642B8FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rightRing = Paint()
      ..color = const Color(0x66FF7043)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.25, floorY + 8),
        width: w * 0.42,
        height: 18,
      ),
      leftRing,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.75, floorY + 8),
        width: w * 0.42,
        height: 18,
      ),
      rightRing,
    );

    final centreMark = Paint()
      ..color = const Color(0x4479D9FF)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(centerX, h * 0.57),
      Offset(centerX, floorY),
      centreMark,
    );

    super.render(canvas);
  }

  @override
  Future<void> onLoad() async {
    await Sfx.preload();
    for (var side = 0; side < 2; side++) {
      for (final fighter in before.teams[side]) {
        final image = await images.load(
          'characters/${fighter.character.id}.png',
        );
        final sprite = FighterSprite(
          art: Sprite(image),
          name: fighter.character.name,
          maxHp: fighter.character.maxHp,
          hp: fighter.hp,
          faceLeft: side == 1, // Player 2 faces Player 1
        );
        _sprites[side].add(sprite);
        add(sprite);
      }
    }
    _layout();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _layout();
  }

  /// Player 1 on the left, Player 2 on the right, one row per fighter.
  void _layout() {
    final rowHeight = size.y / 3;
    for (var side = 0; side < 2; side++) {
      final x = side == 0 ? size.x * 0.22 : size.x * 0.78;
      for (var i = 0; i < _sprites[side].length; i++) {
        _sprites[side][i].position = Vector2(x, rowHeight * (i + 0.5) - 8);
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_finished) return;

    _wait -= dt;
    if (_wait > 0) return;

    if (_nextEvent < events.length) {
      final event = events[_nextEvent++];
      _play(event);
      _wait = _pause(event);
    } else {
      _finished = true;
      onFinished();
    }
  }

  /// Quick stances go fast; hits and big moments get more time.
  double _pause(BattleEvent e) => switch (e.type) {
    BattleEventType.defend ||
    BattleEventType.shieldWall ||
    BattleEventType.stunned => 0.25,
    BattleEventType.knockedOut => 0.6,
    _ => 0.9,
  };

  void _play(BattleEvent e) {
    final actor = _sprites[e.actorSide][e.actorIndex];
    final target = e.targetSide == null
        ? null
        : _sprites[e.targetSide!][e.targetIndex!];

    switch (e.type) {
      case BattleEventType.attack:
      case BattleEventType.powerStrike:
        final strong = e.type == BattleEventType.powerStrike;
        _lunge(actor, e.actorSide, strong: strong);
        target!.takeDamage(e.amount);
        _shake(target, strong: strong);
        _pulse(target, strong: strong);
        _float(target, '-${e.amount}', strong ? _amber : _red);
        if (strong) _float(actor, 'POWER STRIKE!', _amber);
        Sfx.play(strong ? 'power_strike.wav' : 'hit.wav');
      case BattleEventType.mend:
        target!.heal(e.amount);
        _pulse(target, healing: true);
        _float(target, e.amount == 0 ? 'FULL HP' : '+${e.amount} HP', _green);
        _float(actor, 'MEND', _green);
        Sfx.play('mend.wav');
      case BattleEventType.stun:
        _lunge(actor, e.actorSide);
        _shake(target!, strong: true);
        _pulse(target, stunned: true);
        _float(target, 'STUNNED!', _purple);
        _float(actor, 'HEX!', _purple);
        Sfx.play('stun.wav');
      case BattleEventType.stunned:
        _shake(actor, strong: false);
        _float(actor, 'TURN LOST', _grey);
      case BattleEventType.defend:
        _pulse(actor, shielded: true);
        _float(actor, 'GUARD', _blue);
        Sfx.play('guard.wav');
      case BattleEventType.shieldWall:
        for (final ally in _sprites[e.actorSide]) {
          if (ally.isAlive) {
            _pulse(ally, shielded: true);
            _float(ally, 'SHIELDED', _blue);
          }
        }
        _float(actor, 'SHIELD WALL!', _blue);
        Sfx.play('guard.wav');
      case BattleEventType.knockedOut:
        _float(actor, 'KNOCKED OUT!', _red);
        Sfx.play('ko.wav');
    }
  }

  /// Step toward the enemy and spring back; abilities travel farther.
  void _lunge(FighterSprite s, int side, {bool strong = false}) {
    s.add(
      MoveEffect.by(
        Vector2(side == 0 ? (strong ? 54 : 40) : (strong ? -54 : -40), 0),
        EffectController(duration: strong ? 0.12 : 0.15, alternate: true),
      ),
    );
  }

  /// A quick impact wobble, stronger for special attacks and stuns.
  void _shake(FighterSprite s, {required bool strong}) {
    s.add(
      MoveEffect.by(
        Vector2(strong ? 10 : 6, 0),
        EffectController(
          duration: strong ? 0.035 : 0.04,
          alternate: true,
          repeatCount: strong ? 5 : 3,
        ),
      ),
    );
  }

  /// A short size pulse makes healing, shields and status effects readable.
  void _pulse(
    FighterSprite s, {
    bool strong = false,
    bool healing = false,
    bool shielded = false,
    bool stunned = false,
  }) {
    final amount = strong ? 0.2 : 0.12;
    s._picture.add(
      ScaleEffect.by(
        Vector2.all(amount),
        EffectController(
          duration: healing ? 0.16 : 0.1,
          alternate: true,
          repeatCount: healing || shielded ? 2 : 1,
        ),
      ),
    );
    if (shielded) _float(s, '✦', _blue);
    if (stunned) _float(s, '✧', _purple);
  }

  /// Text that drifts upward, then removes itself.
  void _float(FighterSprite at, String text, Color color) {
    final label = TextComponent(
      text: text,
      anchor: Anchor.center,
      position: at.position + Vector2(0, -at.height / 2 - 14),
      priority: 10,
      textRenderer: TextPaint(
        style: TextStyle(
          color: color,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
    add(label);
    label.add(
      SequenceEffect([
        MoveEffect.by(Vector2(0, -36), EffectController(duration: 0.8)),
        RemoveEffect(),
      ]),
    );
  }
}
