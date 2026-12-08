import 'character.dart';

/// A team bonus that switches on when the team has all of [roles].
class Synergy {
  const Synergy({
    required this.name,
    required this.description,
    required this.roles,
    this.hp = 0,
    this.attack = 0,
    this.defense = 0,
    this.speed = 0,
  });

  final String name;
  final String description;
  final Set<Role> roles;
  final int hp;
  final int attack;
  final int defense;
  final int speed;
}

const List<Synergy> allSynergies = [
  Synergy(
    name: 'Vanguard',
    description: 'Tank + Damage: +2 attack',
    roles: {Role.tank, Role.damage},
    attack: 2,
  ),
  Synergy(
    name: 'Lifeline',
    description: 'Tank + Support: +10 HP',
    roles: {Role.tank, Role.support},
    hp: 10,
  ),
  Synergy(
    name: 'Pressure',
    description: 'Damage + Controller: +1 speed',
    roles: {Role.damage, Role.controller},
    speed: 1,
  ),
  Synergy(
    name: 'Mastermind',
    description: 'Support + Controller: +1 defense',
    roles: {Role.support, Role.controller},
    defense: 1,
  ),
];

/// The synergies this team qualifies for.
List<Synergy> activeSynergies(List<Character> team) {
  final roles = team.map((c) => c.role).toSet();
  return [
    for (final s in allSynergies)
      if (roles.containsAll(s.roles)) s,
  ];
}

/// The team with all active bonuses applied. Returns new characters.
List<Character> applySynergies(List<Character> team) {
  final active = activeSynergies(team);
  int total(int Function(Synergy) pick) =>
      active.fold(0, (sum, s) => sum + pick(s));

  return [
    for (final c in team)
      c.copyWith(
        maxHp: c.maxHp + total((s) => s.hp),
        attack: c.attack + total((s) => s.attack),
        defense: c.defense + total((s) => s.defense),
        speed: c.speed + total((s) => s.speed),
      ),
  ];
}
