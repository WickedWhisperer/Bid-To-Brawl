import 'element_type.dart';
import 'status_type.dart';

final class MoveDef {
  const MoveDef({
    required this.id,
    required this.name,
    required this.element,
    required this.targetType,
    required this.powerMult,
    required this.staminaCost,
    required this.cooldown,
    required this.statusType,
    required this.statusChance,
    required this.statusDuration,
    this.healPercent = 0.0,
    this.shieldPercent = 0.0,
    this.staminaRestore = 0,
    required this.description,
  });

  final String id;
  final String name;
  final ElementType element;
  final TargetType targetType;
  final double powerMult;
  final int staminaCost;
  final int cooldown;
  final StatusType? statusType;
  final double statusChance;
  final int statusDuration;
  final double healPercent;
  final double shieldPercent;
  final int staminaRestore;
  final String description;

  factory MoveDef.fromJson(Map<String, dynamic> json) => MoveDef(
        id: json['id'] as String,
        name: json['name'] as String,
        element: ElementType.fromJson(json['element'] as String),
        targetType: TargetType.values.byName(json['targetType'] as String),
        powerMult: (json['powerMult'] as num).toDouble(),
        staminaCost: json['staminaCost'] as int,
        cooldown: json['cooldown'] as int,
        statusType: json['statusType'] == null
            ? null
            : StatusType.values.byName(json['statusType'] as String),
        statusChance: (json['statusChance'] as num).toDouble(),
        statusDuration: json['statusDuration'] as int,
        healPercent: (json['healPercent'] as num?)?.toDouble() ?? 0.0,
        shieldPercent: (json['shieldPercent'] as num?)?.toDouble() ?? 0.0,
        staminaRestore: (json['staminaRestore'] as num?)?.toInt() ?? 0,
        description: json['description'] as String,
      );
}
