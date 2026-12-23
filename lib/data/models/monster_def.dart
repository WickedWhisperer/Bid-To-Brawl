import 'package:bid_to_brawl/data/models/element_type.dart';

final class MonsterDef {
  const MonsterDef({
    required this.id,
    required this.name,
    required this.element,
    required this.role,
    required this.flavorTitle,
    required this.bio,
    required this.hp,
    required this.atk,
    required this.spd,
    required this.stam,
    required this.moveIds,
    required this.specialMoveId,
    required this.isBoss,
    required this.permanentStunImmune,
    required this.isPlayable,
    required this.spritePath,
  });

  final String id;
  final String name;
  final ElementType element;
  final String role;
  final String flavorTitle;
  final String bio;
  final int hp;
  final int atk;
  final int spd;
  final int stam;
  final List<String> moveIds;
  final String specialMoveId;
  final bool isBoss;
  final bool permanentStunImmune;
  final bool isPlayable;
  final String spritePath;

  factory MonsterDef.fromJson(Map<String, dynamic> json) => MonsterDef(
    id: json['id'] as String,
    name: json['name'] as String,
    element: ElementType.fromJson(json['element'] as String),
    role: json['role'] as String,
    flavorTitle: json['flavorTitle'] as String,
    bio: json['bio'] as String,
    hp: json['hp'] as int,
    atk: json['atk'] as int,
    spd: json['spd'] as int,
    stam: json['stam'] as int,
    moveIds: List<String>.unmodifiable(json['moveIds'] as List<dynamic>),
    specialMoveId: json['specialMoveId'] as String,
    isBoss: json['isBoss'] as bool,
    permanentStunImmune: json['permanentStunImmune'] as bool,
    isPlayable: json['isPlayable'] as bool,
    spritePath: json['spritePath'] as String,
  );
}
