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
}
