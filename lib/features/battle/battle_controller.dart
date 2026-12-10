import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/match_record.dart';
import '../history/history_controller.dart';
import '../../domain/battle.dart';
import '../../domain/synergy.dart';
import '../auction/auction_controller.dart';

enum BattlePhase { handoff, choosing, report, over }

class BattleUiState {
  const BattleUiState({required this.battle,required this.before,required this.phase,required this.side,required this.events,required this.eventLog});
  final BattleState battle;
  final BattleState before;
  final BattlePhase phase;
  final int side;
  final List<BattleEvent> events;
  final List<BattleEvent> eventLog;
  int get activeIndex => battle.activeTurn?.index ?? 0;
  BattleUiState copyWith({BattleState? battle,BattleState? before,BattlePhase? phase,int? side,List<BattleEvent>? events,List<BattleEvent>? eventLog}) => BattleUiState(battle:battle??this.battle,before:before??this.before,phase:phase??this.phase,side:side??this.side,events:events??this.events,eventLog:eventLog??this.eventLog);
}

class BattleController extends Notifier<BattleUiState> {
  @override
  BattleUiState build()=>_freshBattle();
  BattleUiState _freshBattle() {
    final teams=ref.read(auctionControllerProvider).auction.teams;
    final battle=BattleState.start(applySynergies(teams[0]),applySynergies(teams[1]));
    final first=battle.activeTurn!;
    return BattleUiState(battle:battle,before:battle,phase:BattlePhase.handoff,side:first.side,events:const[],eventLog:const[]);
  }
  void start()=>state=_freshBattle();
  void ready() {
    final turn=state.battle.activeTurn;
    if(turn==null) { nextRound(); return; }
    if(state.battle.teams[turn.side][turn.index].stunned) { _resolve(null); return; }
    state=state.copyWith(phase:BattlePhase.choosing);
  }
  void submitAction(BattleAction action)=>_resolve(action);
  void _resolve(BattleAction? action) {
    final before=state.battle;
    final actor=before.activeTurn!;
    final result=before.resolveTurn(action);
    state=state.copyWith(before:before,battle:result.state,events:result.events,eventLog:[...state.eventLog,...result.events],phase:BattlePhase.report,side:actor.side);
  }
  void nextRound() {
    final battle=state.battle;
    if(battle.isOver) {
      ref.read(historyControllerProvider.notifier).add(MatchRecord(playedAt:DateTime.now(),winner:battle.winner,rounds:battle.round>BattleState.maxRounds?BattleState.maxRounds:battle.round,teamOne:[for(final f in battle.teams[0]) f.character.name],teamTwo:[for(final f in battle.teams[1]) f.character.name]));
      state=state.copyWith(phase:BattlePhase.over);
      return;
    }
    final next=battle.activeTurn!;
    state=state.copyWith(side:next.side,phase:next.side==state.side?BattlePhase.choosing:BattlePhase.handoff);
  }
}

final battleControllerProvider=NotifierProvider<BattleController,BattleUiState>(BattleController.new);
