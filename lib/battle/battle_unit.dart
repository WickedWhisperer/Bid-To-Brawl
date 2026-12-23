import 'package:bid_to_brawl/data/models/monster_def.dart';

/// Mutable combat-time state for one monster.
final class BattleUnit {
  BattleUnit({
    required this.instanceId,
    required this.monsterDef,
    required this.team,
    required this.slotIndex,
    int? maxHp,
    int? hp,
    int? atk,
    int? spd,
    int? maxStamina,
    int? stamina,
    this.shield = 0,
    this.shieldTurns = 0,
    this.burnTurns = 0,
    this.stunTurns = 0,
    this.stunImmuneTurns = 0,
    bool? permanentStunImmune,
    this.empowerTurns = 0,
    this.specialReady = false,
    Map<String, int>? cooldowns,
    bool? isBoss,
    double scale = 1.0,
    String? tintHex,
    int? minionHpOverride,
    double minionAtkScale = 1.0,
    double? minionScale,
    String? minionTintHex,
  }) : maxHp = minionHpOverride ?? maxHp ?? monsterDef.hp,
       hp = hp ?? minionHpOverride ?? maxHp ?? monsterDef.hp,
       atk = ((atk ?? monsterDef.atk) * minionAtkScale).round(),
       spd = spd ?? monsterDef.spd,
       maxStamina = maxStamina ?? 100,
       stamina = stamina ?? 100,
       permanentStunImmune =
           permanentStunImmune ?? monsterDef.permanentStunImmune,
       cooldowns = cooldowns ?? <String, int>{},
       isBoss = isBoss ?? monsterDef.isBoss,
       scale = minionScale ?? scale,
       tintHex = minionTintHex ?? tintHex;

  final String instanceId;
  final MonsterDef monsterDef;
  final int team;
  final int slotIndex;
  final int maxHp;
  int hp;
  final int atk;
  final int spd;
  final int maxStamina;
  int stamina;
  int shield;
  int shieldTurns;
  int burnTurns;
  int stunTurns;
  int stunImmuneTurns;
  final bool permanentStunImmune;
  int empowerTurns;
  bool specialReady;
  final Map<String, int> cooldowns;
  final bool isBoss;
  final double scale;
  final String? tintHex;

  bool get isAlive => hp > 0;
  bool get isStunImmune => permanentStunImmune || stunImmuneTurns > 0;

  void clampHp() => hp = hp.clamp(0, maxHp);
  void clampStamina() => stamina = stamina.clamp(0, maxStamina);

  void tickCooldowns() {
    for (final moveId in cooldowns.keys.toList()) {
      final remaining = cooldowns[moveId]! - 1;
      if (remaining <= 0) {
        cooldowns.remove(moveId);
      } else {
        cooldowns[moveId] = remaining;
      }
    }
  }
}
