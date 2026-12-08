import 'dart:math' show max, min;
import 'dart:ui' show Canvas, Color, Paint, RRect, Radius, Rect, VoidCallback;

import 'sfx.dart';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/game.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart' show FontWeight, TextStyle;

import '../../domain/battle.dart';
import '../../domain/character.dart';

const _white = Color(0xFFFFFFFF);
const _red = Color(0xFFFF5252);
const _amber = Color(0xFFFFC107);
const _green = Color(0xFF66BB6A);
const _purple = Color(0xFFB388FF);
const _blue = Color(0xFF64B5F6);
const _grey = Color(0xFFBDBDBD);

Color _roleColor(Role role) => switch (role) {
  Role.tank => const Color(0xFF4F7CAC),
  Role.damage => const Color(0xFFD1495B),
  Role.support => const Color(0xFF66A182),
  Role.controller => const Color(0xFF9B72AA),
};

/// One fighter drawn as a rounded box with a name and an HP bar.
class FighterSprite extends PositionComponent {
  FighterSprite({
    required this.name,
    required this.color,
    required this.maxHp,
    required this.hp,
  }) : super(size: Vector2.all(56), anchor: Anchor.center);

  final String name;
  final Color color;
  final int maxHp;
  int hp;

  final Paint _paint = Paint();

  bool get isAlive => hp > 0;

  void takeDamage(int amount) => hp = max(0, hp - amount);
  void heal(int amount) => hp = min(maxHp, hp + amount);

  @override
  Future<void> onLoad() async {
    add(
      TextComponent(
        text: name,
        anchor: Anchor.bottomCenter,
        position: Vector2(width / 2, -4),
        textRenderer: TextPaint(
          style: const TextStyle(color: _white, fontSize: 12),
        ),
      ),
    );
  }

  @override
  void render(Canvas canvas) {
    _paint.color = isAlive ? color : const Color(0xFF444444);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, width, height),
        const Radius.circular(10),
      ),
      _paint,
    );

    // HP bar under the box.
    final fraction = hp <= 0 ? 0.0 : hp / maxHp;
    _paint.color = const Color(0xFF333333);
    canvas.drawRect(Rect.fromLTWH(0, height + 6, width, 6), _paint);
    _paint.color = _green;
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

  @override
  Future<void> onLoad() async {
    await Sfx.preload();
    for (var side = 0; side < 2; side++) {
      for (final fighter in before.teams[side]) {
        final sprite = FighterSprite(
          name: fighter.character.name,
          color: _roleColor(fighter.character.role),
          maxHp: fighter.character.maxHp,
          hp: fighter.hp,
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
        _lunge(actor, e.actorSide);
        target!.takeDamage(e.amount);
        _shake(target);
        _float(target, '-${e.amount}', strong ? _amber : _red);
        Sfx.play(strong ? 'power_strike.wav' : 'hit.wav');
      case BattleEventType.mend:
        target!.heal(e.amount);
        _float(target, '+${e.amount}', _green);
        Sfx.play('mend.wav');
      case BattleEventType.stun:
        _lunge(actor, e.actorSide);
        _float(target!, 'STUN', _purple);
        Sfx.play('stun.wav');
      case BattleEventType.stunned:
        _float(actor, 'Stunned', _grey);
      case BattleEventType.defend:
        _float(actor, 'Guard', _blue);
        Sfx.play('guard.wav');
      case BattleEventType.shieldWall:
        _float(actor, 'Shield Wall', _blue);
        Sfx.play('guard.wav');
      case BattleEventType.knockedOut:
        _float(actor, 'KO', _red);
        Sfx.play('ko.wav');
    }
  }

  /// Step toward the enemy and back.
  void _lunge(FighterSprite s, int side) {
    s.add(
      MoveEffect.by(
        Vector2(side == 0 ? 40 : -40, 0),
        EffectController(duration: 0.15, alternate: true),
      ),
    );
  }

  /// A quick side-to-side wobble.
  void _shake(FighterSprite s) {
    s.add(
      MoveEffect.by(
        Vector2(6, 0),
        EffectController(duration: 0.04, alternate: true, repeatCount: 3),
      ),
    );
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
