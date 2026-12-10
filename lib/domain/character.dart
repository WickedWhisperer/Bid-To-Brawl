/// The job a character plays on a team.
enum Role { tank, damage, support, controller }

/// Elemental identities used by the launch roster.
enum Element { water, fire, nature, earth, air, shadow, light, arcane }

enum ElementalMatchup { neutral, strong, weak }

extension ElementRules on Element {
  String get label => switch (this) {
    Element.water => 'Water',
    Element.fire => 'Fire',
    Element.nature => 'Nature',
    Element.earth => 'Earth',
    Element.air => 'Air',
    Element.shadow => 'Shadow',
    Element.light => 'Light',
    Element.arcane => 'Arcane',
  };

  String get symbol => switch (this) {
    Element.water => '💧',
    Element.fire => '🔥',
    Element.nature => '🌿',
    Element.earth => '🪨',
    Element.air => '🌪️',
    Element.shadow => '🌑',
    Element.light => '✨',
    Element.arcane => '🔮',
  };

  /// A simple, balanced cycle: each element counters one other element.
  Element get advantageOver => switch (this) {
    Element.water => Element.fire,
    Element.fire => Element.nature,
    Element.nature => Element.earth,
    Element.earth => Element.air,
    Element.air => Element.shadow,
    Element.shadow => Element.light,
    Element.light => Element.arcane,
    Element.arcane => Element.water,
  };

  ElementalMatchup matchupAgainst(Element defender) {
    if (advantageOver == defender) return ElementalMatchup.strong;
    if (defender.advantageOver == this) return ElementalMatchup.weak;
    return ElementalMatchup.neutral;
  }
}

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
    this.element = Element.arcane,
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
  final Element element;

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
      element: element,
    );
  }
}
