import 'package:bid_to_brawl/auction/auction_engine.dart';
import 'package:bid_to_brawl/auction/auction_models.dart';
import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/ui/screens/auction_screen.dart';
import 'package:bid_to_brawl/ui/screens/battle_screen.dart';
import 'package:bid_to_brawl/ui/screens/ladder_screen.dart';
import 'package:bid_to_brawl/ui/screens/loading_screen.dart';
import 'package:bid_to_brawl/ui/screens/title_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

enum AppRoute {
  loading,
  title,
  draftAuction,
  ladder,
  battle,
  intermissionAuction,
  keyReauction,
  pvpBonusAuction,
  codexPlaceholder,
}

class BidToBrawlApp extends StatefulWidget {
  const BidToBrawlApp({super.key});
  @override
  State<BidToBrawlApp> createState() => BidToBrawlAppState();
}

class BidToBrawlAppState extends State<BidToBrawlApp> {
  SettingsStore? settings;
  GameData? gameData;
  AudioService? audio;
  final RunState runState = RunState();
  RunState? _pvpSession;
  AppRoute route = AppRoute.loading;
  AuctionEngine? _auction;
  BattleEngine? _battle;
  int _stageIndex = 0;
  String? _bountyKey;
  bool _auctionPvp = false;
  final List<ItemDef> _p2Runes = [];
  int _screenKey = 0;

  void _initialized(SettingsStore s, GameData d, AudioService a) =>
      setState(() {
        settings = s;
        gameData = d;
        audio = a;
        route = AppRoute.title;
      });
  void _newLadder() {
    runState.resetForNewRun();
    _auctionPvp = false;
    _auction = AuctionEngine.forMonsterDraft(
      playableMonsters: gameData!.playableMonsters,
      isLocalPvp: false,
    );
    setState(() => route = AppRoute.draftAuction);
  }

  void _continue() => setState(() => route = AppRoute.ladder);
  void _startPvp() {
    _pvpSession = RunState()..mode = RunMode.localPvp;
    _p2Runes.clear();
    _auctionPvp = true;
    _auction = AuctionEngine.forMonsterDraft(
      playableMonsters: gameData!.playableMonsters,
      isLocalPvp: true,
    );
    setState(() => route = AppRoute.draftAuction);
  }

  void _auctionFinished(AuctionSummary summary) {
    if (_auctionPvp && summary.mode == AuctionMode.monsterDraft) {
      _auction = AuctionEngine.forPvpBonusLot(
        allItems: gameData!.itemsById.values.toList(),
        p1Gold: _pvpSession!.p1Gold,
        p2Gold: _pvpSession!.p2Gold,
      );
      setState(() => route = AppRoute.pvpBonusAuction);
      return;
    }
    if (summary.mode == AuctionMode.pvpBonusLot) {
      final session = _pvpSession!;
      final runeId = summary.results
          .where((r) => r.winnerId == 'p1' || r.winnerId == 'p2')
          .map((r) => r.lot.itemDef?.id)
          .whereType<String>()
          .firstOrNull;
      if (runeId != null) {
        final item = gameData!.getItem(runeId);
        if (summary.results.any(
          (r) => r.winnerId == 'p1' && r.lot.itemDef?.id == runeId,
        )) {
          session.applyRune(item);
        } else {
          _p2Runes.add(item);
        }
      }
      _battle = BattleEngine.forLocalPvp(
        gameData: gameData!,
        p1TeamIds: session.p1TeamIds,
        p2TeamIds: session.p2TeamIds,
        p1Runes: session.activeRunes,
        p2Runes: _p2Runes,
      );
      setState(() => route = AppRoute.battle);
      return;
    }
    setState(() => route = AppRoute.ladder);
  }

  void _fight(int index) {
    _stageIndex = index;
    final stage = gameData!.getStage(index);
    _battle = BattleEngine.forLadderStage(
      gameData: gameData!,
      stage: stage,
      p1TeamIds: runState.p1TeamIds,
      rivalDraftedIds: runState.rivalDraftedIds,
      activeRunes: runState.activeRunes,
      permAtkBonus: runState.permAtkBonus,
      initialP1HpById: runState.monsterCurrentHp,
    );
    _bountyKey = null;
    setState(() => route = AppRoute.battle);
  }

  void _startBounty(String key) {
    _bountyKey = key;
    _stageIndex = 0;
    final s = gameData!.getStage(0);
    _battle = BattleEngine.forLadderStage(
      gameData: gameData!,
      stage: s,
      p1TeamIds: runState.p1TeamIds,
      rivalDraftedIds: runState.rivalDraftedIds,
      activeRunes: runState.activeRunes,
      permAtkBonus: runState.permAtkBonus,
      initialP1HpById: runState.monsterCurrentHp,
    );
    setState(() => route = AppRoute.battle);
  }

  void _openIntermission(String key) {
    _auction = AuctionEngine.forIntermission(
      allItems: gameData!.itemsById.values.toList(),
      keyId: key,
      playerGold: runState.p1Gold,
      ownedRuneIds: runState.activeRunes.map((r) => r.id).toList(),
    );
    setState(() => route = AppRoute.intermissionAuction);
  }

  void _openReauction(String key) {
    _auction = AuctionEngine.forKeyReauction(
      keyItem: gameData!.getItem(key),
      playerGold: runState.p1Gold,
    );
    setState(() => route = AppRoute.keyReauction);
  }

  void _retry() {
    if (_auctionPvp) {
      _startPvp();
      return;
    }
    for (final id in runState.p1TeamIds) {
      runState.monsterCurrentHp.remove(id);
    }
    _fight(_stageIndex);
  }

  void _rematch() => _startPvp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: settings == null
        ? LoadingScreen(onComplete: _initialized)
        : AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _screen(),
          ),
  );
  Widget _screen() {
    final s = settings!, d = gameData!, a = audio!;
    switch (route) {
      case AppRoute.loading:
        return const SizedBox.shrink();
      case AppRoute.title:
        return TitleScreen(
          key: ValueKey('title'),
          gameData: d,
          settingsStore: s,
          audioService: a,
          hasActiveRun:
              runState.p1TeamIds.length == 3 &&
              !runState.clearedStages.contains(3),
          onNewLadder: _newLadder,
          onContinue: _continue,
          onLocalPvp: _startPvp,
          onOpenCodex: () => setState(() => route = AppRoute.codexPlaceholder),
        );
      case AppRoute.ladder:
        return LadderScreen(
          key: ValueKey('ladder'),
          gameData: d,
          runState: runState,
          settingsStore: s,
          audioService: a,
          onFightStage: _fight,
          onStartBountySkirmish: _startBounty,
          onHome: () => setState(() => route = AppRoute.title),
        );
      case AppRoute.draftAuction:
      case AppRoute.intermissionAuction:
      case AppRoute.keyReauction:
      case AppRoute.pvpBonusAuction:
        return AuctionScreen(
          key: ValueKey('auction-${_screenKey++}'),
          engine: _auction!,
          gameData: d,
          settingsStore: s,
          audioService: a,
          runState: _auctionPvp ? _pvpSession! : runState,
          isLocalPvp: _auctionPvp,
          onAuctionFinished: _auctionFinished,
          onExitToMenu: () => setState(() => route = AppRoute.title),
        );
      case AppRoute.battle:
        final pvp = _auctionPvp;
        final stage = pvp ? null : d.getStage(_stageIndex);
        return BattleScreen(
          key: ValueKey('battle-${_screenKey++}'),
          engine: _battle!,
          gameData: d,
          settingsStore: s,
          audioService: a,
          backgroundId: stage?.backgroundId ?? 'dusk_canyon',
          stageLabel: pvp
              ? 'LOCAL PVP'
              : _bountyKey == null
              ? 'STAGE ${_stageIndex + 1}'
              : 'BOUNTY SKIRMISH',
          isLocalPvp: pvp,
          isBossStage: stage?.isBossStage ?? false,
          runState: pvp ? null : runState,
          stage: stage,
          isBountySkirmish: _bountyKey != null,
          bountyKeyId: _bountyKey,
          onProceedToIntermissionAuction: _openIntermission,
          onProceedToKeyReauction: _openReauction,
          onRetryStage: _retry,
          onRematchPvpAuction: _rematch,
          onReturnToLadder: () => setState(() => route = AppRoute.ladder),
          onNewRun: _newLadder,
          onExitToMenu: () => setState(
            () => route = pvp || stage?.isBossStage == true
                ? AppRoute.title
                : AppRoute.ladder,
          ),
        );
      case AppRoute.codexPlaceholder:
        return Scaffold(
          backgroundColor: const Color(0xff101827),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'BESTIARIUM — COMING NEXT',
                  style: TextStyle(color: Color(0xffffd54f), fontSize: 28),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => setState(() => route = AppRoute.title),
                  child: const Text('BACK'),
                ),
              ],
            ),
          ),
        );
    }
  }
}
