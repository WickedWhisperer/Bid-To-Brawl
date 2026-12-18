final class StageDef {
  StageDef({
    required this.index,
    required this.name,
    required this.backgroundId,
    required List<String> enemyMonsterIds,
    required this.enemyHpScale,
    required this.enemyAtkScale,
    required this.enemyTintHex,
    required this.usesRivalDraft,
    required this.minionHpOverride,
    required this.minionAtkScale,
    required this.minionScale,
    required this.minionTintHex,
    required this.goldReward,
    required this.bonusGold,
    required this.intermissionKeyId,
    required this.isBossStage,
  }) : enemyMonsterIds = List.unmodifiable(enemyMonsterIds);

  final int index;
  final String name;
  final String backgroundId;
  final List<String> enemyMonsterIds;
  final double enemyHpScale;
  final double enemyAtkScale;
  final String? enemyTintHex;
  final bool usesRivalDraft;
  final int? minionHpOverride;
  final double? minionAtkScale;
  final double? minionScale;
  final String? minionTintHex;
  final int goldReward;
  final int bonusGold;
  final String? intermissionKeyId;
  final bool isBossStage;

  factory StageDef.fromJson(Map<String, dynamic> json) => StageDef(
        index: json['index'] as int,
        name: json['name'] as String,
        backgroundId: json['backgroundId'] as String,
        enemyMonsterIds: (json['enemyMonsterIds'] as List<dynamic>).cast<String>(),
        enemyHpScale: (json['enemyHpScale'] as num).toDouble(),
        enemyAtkScale: (json['enemyAtkScale'] as num).toDouble(),
        enemyTintHex: json['enemyTintHex'] as String?,
        usesRivalDraft: json['usesRivalDraft'] as bool,
        minionHpOverride: (json['minionHpOverride'] as num?)?.toInt(),
        minionAtkScale: (json['minionAtkScale'] as num?)?.toDouble(),
        minionScale: (json['minionScale'] as num?)?.toDouble(),
        minionTintHex: json['minionTintHex'] as String?,
        goldReward: json['goldReward'] as int,
        bonusGold: json['bonusGold'] as int,
        intermissionKeyId: json['intermissionKeyId'] as String?,
        isBossStage: json['isBossStage'] as bool,
      );
}
