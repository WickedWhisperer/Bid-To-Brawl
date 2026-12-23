import 'dart:async';

import 'package:bid_to_brawl/battle/ai_controller.dart';
import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/models/stage_def.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/game/bid_to_brawl_game.dart';
import 'package:bid_to_brawl/ui/overlays/battle_hud_overlay.dart';
import 'package:bid_to_brawl/ui/overlays/pause_settings_overlay.dart';
import 'package:bid_to_brawl/ui/overlays/result_overlay.dart';
import 'package:bid_to_brawl/ui/overlays/unit_bars_overlay.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

class BattleScreen extends StatefulWidget {
  const BattleScreen({
    super.key,
    required this.engine,
    required this.gameData,
    required this.settingsStore,
    required this.audioService,
    required this.backgroundId,
    required this.stageLabel,
    this.arenaTintColor,
    this.isLocalPvp = false,
    this.isBossStage = false,
    this.onBattleFinished,
    this.onExitToMenu,
    this.runState,
    this.stage,
    this.isBountySkirmish = false,
    this.bountyKeyId,
    this.onProceedToIntermissionAuction,
    this.onProceedToKeyReauction,
    this.onRetryStage,
    this.onRematchPvpAuction,
    this.onReturnToLadder,
    this.onNewRun,
  });

  final BattleEngine engine;
  final GameData gameData;
  final SettingsStore settingsStore;
  final AudioService audioService;
  final String backgroundId;
  final Color? arenaTintColor;
  final String stageLabel;
  final bool isLocalPvp;
  final bool isBossStage;
  final void Function(
    BattleEnded event, {
    required bool forfeited,
    required List<BattleUnit> finalUnits,
  })?
  onBattleFinished;
  final VoidCallback? onExitToMenu;
  final RunState? runState;
  final StageDef? stage;
  final bool isBountySkirmish;
  final String? bountyKeyId;
  final void Function(String keyId)? onProceedToIntermissionAuction;
  final void Function(String keyId)? onProceedToKeyReauction;
  final VoidCallback? onRetryStage;
  final VoidCallback? onRematchPvpAuction;
  final VoidCallback? onReturnToLadder;
  final VoidCallback? onNewRun;

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with WidgetsBindingObserver {
  static const _secondaryGradient = [Color(0xFF5D6B82), Color(0xFF2D394F)];
  static const _secondaryLip = Color(0xFF1B2333);

  late final BidToBrawlGame game;
  late Map<String, DisplayUnitSnapshot> snapshots;
  int? targetSkill;
  Set<String> validTargets = {};
  double speed = 1;
  bool auto = false;
  bool paused = false;
  bool ended = false;
  bool _outcomeApplied = false;
  String? banner;
  int _generation = 0;
  bool _started = false;
  BattleOutcomeSummary? _summary;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.audioService.setCombatMode(true);
    snapshots = _capture();
    game = BidToBrawlGame(
      backgroundId: widget.backgroundId,
      arenaTintColor: widget.arenaTintColor,
      initialUnits: widget.engine.units,
      audioService: widget.audioService,
      onUnitTapped: _onUnitTap,
      onSkillBannerChanged: (n, e, s) {
        if (!mounted) {
          return;
        }
        setState(() {
          if (n == null) {
            banner = null;
          } else {
            final elem = e?.label.toUpperCase();
            banner = [
              ?elem,
              n,
              if (s != null && s.isNotEmpty) s,
            ].join('  ');
          }
        });
      },
      onVisualStateDirty: (_) => _refresh(),
      onBattleEnded: _finish,
    );
    unawaited(
      widget.audioService.playMusic(
        widget.isBossStage ? MusicTrack.boss : MusicTrack.battle,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Map<String, DisplayUnitSnapshot> _capture() => Map.unmodifiable({
    for (final u in widget.engine.units)
      u.instanceId: DisplayUnitSnapshot.fromUnit(u),
  });

  void _refresh() {
    if (mounted) {
      setState(() => snapshots = _capture());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.audioService.resumeFromLifecycle());
    } else {
      unawaited(widget.audioService.pauseForLifecycle());
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) {
        _togglePause();
      }
    },
    child: Scaffold(
      backgroundColor: AppPalette.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(child: GameWidget(game: game)),
          UnitBarsOverlay(
            game: game,
            engine: widget.engine,
            snapshots: snapshots,
            validTargetIds: validTargets,
            previewMove: targetSkill,
          ),
          ValueListenableBuilder<bool>(
            valueListenable: game.isAnimatingNotifier,
            builder: (context, animating, _) => BattleHudOverlay(
              engine: widget.engine,
              gameData: widget.gameData,
              audioService: widget.audioService,
              stageLabel: widget.stageLabel,
              isLocalPvp: widget.isLocalPvp,
              auto: auto,
              animSpeed: speed,
              isAnimating: animating,
              targetingIndex: targetSkill,
              activeSkillBanner: banner,
              onSpeed: (v) {
                speed = v;
                game.setAnimSpeed(v);
                setState(() {});
              },
              onAuto: (v) {
                setState(() => auto = v);
                _driveTurn();
              },
              onPause: _pause,
              onExit: _confirmForfeit,
              onSkill: _selectSkill,
              onCharge: () => _execute(BattleAction.recharge()),
            ),
          ),
          if (paused)
            PauseSettingsOverlay(
              settingsStore: widget.settingsStore,
              audioService: widget.audioService,
              onResume: _resume,
              onForfeit: _confirmForfeit,
              onInstantWin: () => _finish(
                BattleEnded(
                  0,
                  widget.engine.turnsTaken,
                  widget.engine.totalPlayerDamage,
                  widget.engine.team0Units.where((u) => u.isAlive).length,
                ),
              ),
            ),
          if (_summary != null)
            ResultOverlay(
              summary: _summary!,
              onAuctionHouse: _goAuction,
              onKeyReauction: _goReauction,
              onRetryStage: _retry,
              onRematchPvpAuction: () => _route(widget.onRematchPvpAuction),
              onLadderMap: () => _route(widget.onReturnToLadder),
              onNewRun: () => _route(widget.onNewRun),
              onMainMenu: () => _route(widget.onExitToMenu),
            ),
        ],
      ),
    ),
  );

  Future<void> _start() async {
    if (_started) {
      return;
    }
    _started = true;
    await Future<void>.delayed(const Duration(milliseconds: 140));
    if (!mounted) {
      return;
    }
    await _play(widget.engine.startBattle());
  }

  Future<void> _play(List<BattleEvent> events) async {
    await game.playEvents(events);
    if (!mounted) {
      return;
    }
    _refresh();
    _driveTurn();
  }

  void _driveTurn() {
    if (!mounted || ended || paused || game.isAnimatingNotifier.value) {
      return;
    }
    final unit = widget.engine.currentUnit;
    if (unit == null) {
      return;
    }
    final ai = widget.isLocalPvp
        ? auto && unit.team == 0
        : unit.team == 1 || auto;
    if (ai) {
      final gen = ++_generation;
      Future<void>.delayed(Duration(milliseconds: (650 / speed).round()), () {
        if (!mounted || gen != _generation || paused || ended) {
          return;
        }
        _execute(AIController().chooseAction(widget.engine));
      });
    }
  }

  void _selectSkill(int index) {
    final u = widget.engine.currentUnit;
    if (u == null ||
        ended ||
        paused ||
        (!widget.isLocalPvp && u.team == 1) ||
        (widget.isLocalPvp && auto && u.team == 0) ||
        game.isAnimatingNotifier.value) {
      return;
    }
    if (targetSkill == index) {
      _cancelTarget();
      return;
    }
    if (!widget.engine.isSkillUsable(index)) {
      unawaited(widget.audioService.playSfx(SfxId.uiLocked));
      return;
    }
    final move = widget.engine.getSkillMove(index);
    if (move == null) return;
    final targets = widget.engine.getValidTargets(index);
    final all = targets.expand((e) => e).toList();
    if (move.targetType == TargetType.self ||
        move.targetType == TargetType.allEnemies ||
        move.targetType == TargetType.allAllies ||
        all.length <= 1) {
      _execute(BattleAction.skill(index, targets.first));
      return;
    }
    setState(() {
      targetSkill = index;
      validTargets = all.toSet();
    });
    game.highlightValidTargets(all);
  }

  void _onUnitTap(String id) {
    final i = targetSkill;
    if (i == null ||
        ended ||
        paused ||
        game.isAnimatingNotifier.value ||
        !validTargets.contains(id)) {
      return;
    }
    unawaited(widget.audioService.playSfx(SfxId.uiClick));
    final lists = widget.engine.getValidTargets(i);
    final target = lists.firstWhere((l) => l.contains(id), orElse: () => [id]);
    _cancelTarget();
    _execute(BattleAction.skill(i, target));
  }

  void _cancelTarget() {
    if (!mounted) {
      return;
    }
    setState(() {
      targetSkill = null;
      validTargets = {};
    });
    game.clearHighlights();
  }

  Future<void> _execute(BattleAction action) async {
    if (ended || paused) {
      return;
    }
    _generation++;
    _cancelTarget();
    await _play(widget.engine.submitAction(action));
  }

  void _pause() {
    if (ended || paused) {
      return;
    }
    setState(() => paused = true);
  }

  void _resume() {
    if (ended || !paused) {
      return;
    }
    setState(() => paused = false);
    _driveTurn();
  }

  void _togglePause() {
    if (ended) {
      return;
    }
    if (paused) {
      _resume();
    } else {
      _pause();
    }
  }

  Future<void> _confirmForfeit() async {
    if (!mounted || ended) {
      return;
    }
    if (paused) {
      setState(() => paused = false);
    }
    final message = widget.isLocalPvp
        ? 'Leave this local PvP match now and return to the menu?'
        : widget.isBountySkirmish
        ? 'Leave this bounty skirmish without claiming bonus gold or the key?'
        : 'Leave this battle now and return without claiming stage rewards?';
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: AppPalette.ink.withValues(alpha: 0.72),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppPalette.panelBase,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.gold, width: 2.8),
            boxShadow: const [
              BoxShadow(
                color: AppPalette.ink,
                offset: Offset(0, 6),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const OutlinedText(
                text: 'FORFEIT BATTLE?',
                fontSize: 23,
                strokeWidth: 3,
                fillColor: AppPalette.goldBright,
                maxLines: 1,
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: gameTextStyles.body.copyWith(
                  color: AppPalette.textSecondary,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: GlossyButton(
                      label: 'CANCEL',
                      minHeight: 44,
                      gradientColors: _secondaryGradient,
                      lipColor: _secondaryLip,
                      onPressed: () => Navigator.pop(dialogContext, false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlossyButton.danger(
                      label: 'FORFEIT',
                      minHeight: 44,
                      onPressed: () => Navigator.pop(dialogContext, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || ended) {
      return;
    }
    if (ok == true) {
      final e = BattleEnded(
        1,
        widget.engine.turnsTaken,
        widget.engine.totalPlayerDamage,
        0,
      );
      _finish(e, forfeited: true);
    } else {
      _driveTurn();
    }
  }

  void _finish(BattleEnded e, {bool forfeited = false}) {
    if (ended) {
      return;
    }
    ended = true;
    paused = false;
    targetSkill = null;
    validTargets = {};
    _generation++;
    game.clearHighlights();
    _refresh();
    widget.onBattleFinished?.call(
      e,
      forfeited: forfeited,
      finalUnits: widget.engine.units,
    );
    _settle(e, forfeited);
    if (mounted) {
      setState(() {});
    }
  }

  void _settle(BattleEnded e, bool forfeited) {
    if (_outcomeApplied) {
      return;
    }
    _outcomeApplied = true;
    final won = e.winnerTeam == 0 && !forfeited;
    final run = widget.runState;
    final stage = widget.stage;
    final p1 = widget.engine.team0Units;
    final survivors = p1.where((u) => u.hp > 0).length;
    final total = p1.length;
    var base = 0;
    var bonus = 0;
    var bossWins = widget.settingsStore.ladderWins;
    String? key;
    String? keyName;
    if (widget.isLocalPvp) {
      unawaited(
        widget.settingsStore.setPvpPlayed(widget.settingsStore.pvpPlayed + 1),
      );
    } else if (won && (widget.isBountySkirmish || stage != null)) {
      base = widget.isBountySkirmish ? 200 : stage!.goldReward;
      bonus = total > 0 && survivors == total
          ? (widget.isBountySkirmish ? 50 : stage!.bonusGold)
          : 0;
      if (run != null) {
        run.p1Gold += base + bonus;
        for (final u in p1) {
          run.monsterCurrentHp[u.monsterDef.id] = u.hp.clamp(0, u.maxHp);
        }
        if (!widget.isBountySkirmish && stage != null) {
          run.clearedStages.add(stage.index);
          if (stage.isBossStage) {
            run.unlockBossIfReady();
          } else if (run.stageIndex <= stage.index) {
            run.stageIndex = (stage.index + 1).clamp(0, 3);
          }
        }
      }
      key = widget.isBountySkirmish
          ? widget.bountyKeyId
          : stage?.intermissionKeyId;
      keyName = key == null ? null : widget.gameData.itemsById[key]?.name;
      if (stage?.isBossStage == true) {
        bossWins = widget.settingsStore.ladderWins + 1;
        unawaited(widget.settingsStore.setLadderWins(bossWins));
        unawaited(widget.settingsStore.setBossUnlocked(true));
      }
    }
    if (!widget.isLocalPvp && !won && run != null) {
      for (final u in p1) {
        run.monsterCurrentHp[u.monsterDef.id] = u.hp.clamp(0, u.maxHp);
      }
    }
    final boss = stage?.isBossStage ?? widget.isBossStage;
    final label = widget.isBountySkirmish || stage == null
        ? widget.stageLabel
        : 'STAGE ${stage.index + 1}/4 \u2022 ${stage.name}';
    final summary = BattleOutcomeSummary(
      isVictory: won,
      isForfeit: forfeited,
      isLocalPvp: widget.isLocalPvp,
      isBountySkirmish: widget.isBountySkirmish,
      isBossStage: boss,
      winnerTeam: e.winnerTeam,
      stageLabel: label,
      turnsTaken: e.turnsTaken,
      totalPlayerDamage: e.totalPlayerDamage,
      survivingP1Count: forfeited ? 0 : e.survivingP1Count,
      totalP1Count: total,
      baseGoldEarned: base,
      bonusGoldEarned: bonus,
      totalGoldEarned: base + bonus,
      newPlayerGoldBalance: run?.p1Gold ?? 0,
      nextKeyId: key,
      nextKeyName: keyName,
      ownedKeysCount: run?.ownedKeyIds.length ?? 0,
      bossGateUnlocked: run?.hasAllKeys ?? false,
      ladderWins: boss ? bossWins : null,
    );
    _summary = summary;
    unawaited(widget.audioService.duckMusic());
    unawaited(
      widget.audioService.playStinger(
        widget.isLocalPvp || won ? StingerType.victory : StingerType.defeat,
      ),
    );
  }

  void _route(VoidCallback? callback) {
    if (callback != null) {
      callback();
      return;
    }
    final exit = widget.onExitToMenu;
    if (exit != null) {
      exit();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _goAuction() {
    final key = _summary?.nextKeyId;
    if (key != null && widget.onProceedToIntermissionAuction != null) {
      widget.onProceedToIntermissionAuction!(key);
    } else {
      _route(widget.onReturnToLadder);
    }
  }

  void _goReauction() {
    final key = _summary?.nextKeyId;
    if (key != null && widget.onProceedToKeyReauction != null) {
      widget.onProceedToKeyReauction!(key);
    } else {
      _route(widget.onReturnToLadder);
    }
  }

  void _retry() {
    final run = widget.runState;
    if (run != null) {
      for (final u in widget.engine.team0Units) {
        run.monsterCurrentHp.remove(u.monsterDef.id);
      }
    }
    _route(widget.onRetryStage);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.audioService.setCombatMode(false);
    _generation++;
    game.abortPlayback();
    game.dispose();
    super.dispose();
  }
}
