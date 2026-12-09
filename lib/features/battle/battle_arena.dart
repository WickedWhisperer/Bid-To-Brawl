import 'dart:math' show Random, max, min;
import 'dart:ui' show Canvas, Color, Offset, Paint, Rect, VoidCallback;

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

  /// Draw a simple arena floor and team-colored stage accents behind fighters.
  @override
  void render(Canvas canvas) {
    final floorY = size.y * 0.78;
    final centerX = size.x / 2;

    final glow = Paint()..color = const Color(0x183F8CFF);
    canvas.drawRect(
      Rect.fromLTWH(0, floorY - 2, size.x, size.y - floorY + 2),
      glow,
    );

    final floorLine = Paint()
      ..color = const Color(0x665D5A86)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(0, floorY), Offset(size.x, floorY), floorLine);

    final centerLine = Paint()
      ..color = const Color(0x335F5A88)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(centerX, size.y * 0.12),
      Offset(centerX, floorY),
      centerLine,
    );

    final leftAccent = Paint()..color = const Color(0x2242B8FF);
    final rightAccent = Paint()..color = const Color(0x22FF7043);
    canvas.drawRect(
      Rect.fromLTWH(size.x * 0.08, size.y * 0.12, 4, size.y * 0.58),
      leftAccent,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.x * 0.92, size.y * 0.12, 4, size.y * 0.58),
      rightAccent,
    );

    final leftFloor = Paint()..color = const Color(0x1242B8FF);
    final rightFloor = Paint()..color = const Color(0x12FF7043);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x * 0.25, floorY + 8),
        width: size.x * 0.42,
        height: 18,
      ),
      leftFloor,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x * 0.75, floorY + 8),
        width: size.x * 0.42,
        height: 18,
      ),
      rightFloor,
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
