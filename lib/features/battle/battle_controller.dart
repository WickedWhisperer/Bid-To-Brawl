import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/battle.dart';
import '../../domain/synergy.dart';
import '../auction/auction_controller.dart';

/// Which screen of the pass-the-phone flow we're in.
enum BattlePhase { handoff, choosing, report, over }

class BattleUiState {
  const BattleUiState({
    required this.battle,
    required this.before,
    required this.phase,
    required this.side,
    required this.picks,
    required this.events,
  });

  final BattleState battle;

  /// The battle as it was before the last round. The animation starts here.
  final BattleState before;
  final BattlePhase phase;

  /// Whose turn it is to choose (0 or 1).
  final int side;

  /// Actions chosen so far this round, one list per side.
  final List<List<BattleAction?>> picks;

  /// What happened in the last round.
  final List<BattleEvent> events;

  BattleUiState copyWith({
    BattleState? battle,
    BattleState? before,
    BattlePhase? phase,
    int? side,
    List<List<BattleAction?>>? picks,
    List<BattleEvent>? events,
  }) {
    return BattleUiState(
      battle: battle ?? this.battle,
      before: before ?? this.before,
      phase: phase ?? this.phase,
      side: side ?? this.side,
      picks: picks ?? this.picks,
      events: events ?? this.events,
    );
  }
}

class BattleController extends Notifier<BattleUiState> {
  @override
  BattleUiState build() => _freshBattle();

  // We read the teams once instead of watching them, so a new auction can't
  // reset a battle that is still on screen.
  BattleUiState _freshBattle() {
    final teams = ref.read(auctionControllerProvider).auction.teams;
    final battle = BattleState.start(
      applySynergies(teams[0]),
      applySynergies(teams[1]),
    );
    return BattleUiState(
      battle: battle,
      before: battle,
      phase: BattlePhase.handoff,
      side: 0,
      picks: [<BattleAction?>[], <BattleAction?>[]],
      events: const [],
    );
  }

  /// Begins a battle with the teams from the finished auction.
  void start() => state = _freshBattle();

  void ready() => state = state.copyWith(phase: BattlePhase.choosing);

  /// The current player locks in their actions (null for knocked-out fighters).
  void submitActions(List<BattleAction?> actions) {
    final picks = [...state.picks];
    picks[state.side] = actions;

    // Player 2 still has to choose.
    if (state.side == 0) {
      state = state.copyWith(picks: picks, side: 1, phase: BattlePhase.handoff);
      return;
    }

    // Both have chosen: play the round.
    final result = state.battle.resolveRound(picks);
    state = state.copyWith(
      before: state.battle,
      battle: result.state,
      picks: [<BattleAction?>[], <BattleAction?>[]],
      events: result.events,
      phase: BattlePhase.report,
    );
  }

  void nextRound() {
    state = state.battle.isOver
        ? state.copyWith(phase: BattlePhase.over)
        : state.copyWith(side: 0, phase: BattlePhase.handoff);
  }
}

final battleControllerProvider =
    NotifierProvider<BattleController, BattleUiState>(BattleController.new);
