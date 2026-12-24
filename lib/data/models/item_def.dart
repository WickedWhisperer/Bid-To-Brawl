enum ItemKind { sanctumKey, rune, consumable }

enum ConsumableEffect { none, healPercent, fullHealAndAttackBoost }

final class ItemDef {
  const ItemDef({
    required this.id,
    required this.name,
    required this.kind,
    required this.description,
    required this.startBid,
    required this.aiMaxCap,
    required this.statTag,
    required this.value,
    required this.iconPath,
    this.effect = ConsumableEffect.none,
  });

  final String id;
  final String name;
  final ItemKind kind;
  final String description;
  final int startBid;
  final int aiMaxCap;
  final String statTag;
  final double value;
  final String iconPath;
  final ConsumableEffect effect;

  factory ItemDef.fromJson(Map<String, dynamic> json) => ItemDef(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: ItemKind.values.byName(json['kind'] as String),
    description: json['description'] as String,
    startBid: json['startBid'] as int,
    aiMaxCap: json['aiMaxCap'] as int,
    statTag: json['statTag'] as String,
    value: (json['value'] as num).toDouble(),
    iconPath: json['iconPath'] as String,
    effect: json['effect'] == null
        ? ConsumableEffect.none
        : ConsumableEffect.values.byName(json['effect'] as String),
  );
}
