/// The job a character plays on a team.
enum Role { tank, damage, support, controller }

/// One superhero. Immutable: once created, its stats never change.
class Character {
  const Character({
    required this.id,
    required this.name,
    required this.role,
    required this.maxHp,
    required this.attack,
    required this.defense,
    required this.speed,
    required this.baseValue,
  });

  final String id;
  final String name;
  final Role role;
  final int maxHp;
  final int attack;
  final int defense;
  final int speed;

  /// Rough auction price, used for the starting bid hint.
  final int baseValue;

  /// A copy with some stats changed. The original is never modified.
  Character copyWith({int? maxHp, int? attack, int? defense, int? speed}) {
    return Character(
      id: id,
      name: name,
      role: role,
      maxHp: maxHp ?? this.maxHp,
      attack: attack ?? this.attack,
      defense: defense ?? this.defense,
      speed: speed ?? this.speed,
      baseValue: baseValue,
    );
  }
}
