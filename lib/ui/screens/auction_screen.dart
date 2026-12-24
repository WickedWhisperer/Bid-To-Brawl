import 'dart:async';
import 'dart:math' as math;
import 'package:bid_to_brawl/auction/ai_bidder.dart';
import 'package:bid_to_brawl/auction/auction_engine.dart';
import 'package:bid_to_brawl/auction/auction_event.dart';
import 'package:bid_to_brawl/auction/auction_models.dart';
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/ui/overlays/auction_guide_dialogue.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/gavel_timer.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
part 'auction_screen_painters.dart';

part 'auction_screen_presentation.dart';

class AuctionScreen extends StatefulWidget {
  const AuctionScreen({
    super.key,
    required this.engine,
    required this.gameData,
    required this.settingsStore,
    required this.audioService,
    required this.runState,
    this.isLocalPvp = false,
    this.aiPersonality = AiBidderPersonality.broker,
    this.onAuctionFinished,
    this.onExitToMenu,
  });

  final AuctionEngine engine;
  final GameData gameData;
  final SettingsStore settingsStore;
  final AudioService audioService;
  final RunState runState;
  final bool isLocalPvp;
  final AiBidderPersonality aiPersonality;
  final void Function(AuctionSummary summary)? onAuctionFinished;
  final VoidCallback? onExitToMenu;

  @override
  State<AuctionScreen> createState() => _AuctionScreenState();
}

class _AuctionScreenState extends State<AuctionScreen> {
  static const _blue = AppPalette.ctaBlueTop;
  static const _red = AppPalette.ctaRedTop;
  static const _gold = AppPalette.gold;
  static const _panel = AppPalette.panelDeep;
  static const _ink = AppPalette.ink;

  late final AIBidder _ai;
  Timer? _timer;
  int _seconds = 10;
  int _flowGeneration = 0;
  bool _busy = false;
  bool _modalOpen = false;
  bool _summaryApplied = false;
  bool _guideScheduled = false;
  bool _aiThinking = false;
  String? _stamp;
  AuctionSummary? _summary;

  AuctionEngine get engine => widget.engine;
  bool get _timerEnabled => widget.settingsStore.auctionTimerEnabled;
  bool get _humanTurn =>
      engine.activeBidderId != null &&
      engine.bidder(engine.activeBidderId!).isHuman;
  AuctionGuideMode get _guideMode => switch (engine.mode) {
    AuctionMode.monsterDraft => AuctionGuideMode.monsterDraft,
    AuctionMode.pvpBonusLot => AuctionGuideMode.pvpBonusLot,
    AuctionMode.intermission ||
    AuctionMode.keyReauction => AuctionGuideMode.intermission,
  };

  @override
  void initState() {
    super.initState();
    _ai = AIBidder(
      engine.mode == AuctionMode.monsterDraft && !widget.isLocalPvp
          ? (math.Random().nextBool()
                ? AiBidderPersonality.aggressive
                : AiBidderPersonality.bargain)
          : widget.aiPersonality,
    );
    unawaited(widget.audioService.playMusic(MusicTrack.auction));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _enqueue(engine.startAuction());
      if (!_guideScheduled && !widget.settingsStore.auctionGuideSeen) {
        _guideScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showGuide();
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) {
        _confirmExit();
      }
    },
    child: Scaffold(
      backgroundColor: AppPalette.backdrop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _HallBackdrop(),
          SafeArea(
            child: Column(
              children: [
                _header(),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(280.0, box.maxHeight - 16),
                          maxHeight: math.max(280.0, box.maxHeight - 16),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 6, child: _showcase()),
                            const SizedBox(width: 12),
                            Expanded(flex: 4, child: _statusPanel()),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                _actionDock(),
              ],
            ),
          ),
          if (_summary case final summary?) _summaryDialog(summary),
        ],
      ),
    ),
  );

  void _enqueue(List<AuctionEvent> events) {
    if (!mounted || events.isEmpty) {
      return;
    }
    final token = _flowGeneration;
    unawaited(_processEvents(events, token));
  }

  Future<void> _processEvents(List<AuctionEvent> events, int token) async {
    if (_busy) {
      await _waitUntilIdle(token);
      if (!_valid(token)) {
        return;
      }
    }
    _busy = true;
    _cancelTimer();
    if (mounted) {
      setState(() {});
    }
    for (final event in events) {
      if (!_valid(token)) {
        return;
      }
      if (event is LotOpened) {
        _stamp = null;
        _seconds = 10;
        if (mounted) {
          setState(() {});
        }
      }
      if (event is BidPlaced) {
        unawaited(widget.audioService.playSfx(SfxId.bidPlace));
        if (mounted) {
          setState(() {});
        }
      }
      if (event is BidderPassed) {
        unawaited(widget.audioService.playSfx(SfxId.bidPass));
      }
      if (event is GoingWarning) {
        _stamp = event.step == 1 ? 'GOING ONCE!' : 'GOING TWICE!';
        if (mounted) {
          setState(() {});
        }
        await _wait(380, token);
      }
      if (event is LotSold) {
        _stamp = 'SOLD!';
        await _stampBeat(token, playGavel: true);
      }
      if (event is LotAutoAssigned) {
        _stamp = 'AUTO-ASSIGNED!';
        await _stampBeat(token, playGavel: false);
      }
      if (event is LotUnsold) {
        _stamp = 'UNSOLD';
        await _stampBeat(token, playGavel: false);
      }
      if (event is AuctionFinished) {
        _applySummary(event.summary);
        if (mounted) {
          setState(() {});
        }
      }
      if (event is LotOpened && mounted) {
        setState(() {});
      }
    }
    if (!_valid(token)) {
      return;
    }
    _busy = false;
    if (mounted) {
      setState(() {});
    }
    _resumeTurn(token);
  }

  Future<void> _stampBeat(int token, {required bool playGavel}) async {
    if (playGavel) {
      unawaited(widget.audioService.playSfx(SfxId.gavelSlam));
    }
    if (mounted) {
      setState(() {});
    }
    await _wait(650, token);
  }

  Future<void> _wait(int milliseconds, int token) async {
    var remaining = milliseconds;
    while (remaining > 0 && _valid(token)) {
      if (_modalOpen) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      } else {
        final step = math.min(50, remaining);
        await Future<void>.delayed(Duration(milliseconds: step));
        remaining -= step;
      }
    }
  }

  Future<void> _waitUntilIdle(int token) async {
    while (_busy && _valid(token)) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  bool _valid(int token) => mounted && token == _flowGeneration;

  void _resumeTurn(int token) {
    if (!_valid(token) || engine.isFinished || _summary != null || _modalOpen) {
      return;
    }
    if (_humanTurn) {
      _seconds = 10;
      if (_timerEnabled) {
        _startTimer();
      }
    } else if (!_aiThinking) {
      _aiThinking = true;
      unawaited(_runAi(token));
    }
  }

  void _startTimer() {
    _cancelTimer();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _modalOpen || _busy || !_humanTurn) {
        return;
      }
      if (_seconds <= 1) {
        _seconds = 0;
        _cancelTimer();
        if (mounted) {
          setState(() {});
        }
        unawaited(widget.audioService.playSfx(SfxId.gavelSlam));
        _enqueue(engine.handleTimeout());
      } else {
        _seconds--;
        if (mounted) {
          setState(() {});
        }
      }
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _runAi(int token) async {
    final id = engine.activeBidderId;
    if (id == null || engine.bidder(id).isHuman || !_valid(token)) {
      _aiThinking = false;
      return;
    }
    final delay = 650 + math.Random().nextInt(201);
    await _wait(delay, token);
    if (!_valid(token) || _modalOpen || _busy || engine.activeBidderId != id) {
      _aiThinking = false;
      if (_valid(token)) {
        _resumeTurn(token);
      }
      return;
    }
    _aiThinking = false;
    final action = _ai.chooseAction(engine, id);
    _enqueue(
      action.isPass ? engine.pass(id) : engine.placeBid(id, action.bidAmount!),
    );
  }

  void _actBid(int amount) {
    final id = engine.activeBidderId;
    if (id == null || _busy || _modalOpen) {
      return;
    }
    _cancelTimer();
    _enqueue(engine.placeBid(id, amount));
  }

  void _pass() {
    final id = engine.activeBidderId;
    if (id == null || _busy || _modalOpen) {
      return;
    }
    _cancelTimer();
    _enqueue(engine.pass(id));
  }

  void _applySummary(AuctionSummary summary) {
    if (_summaryApplied) {
      return;
    }
    _summaryApplied = true;
    final run = widget.runState;
    if (summary.mode == AuctionMode.monsterDraft) {
      final p1 = summary.results
          .where((r) => r.winnerId == 'p1')
          .map((r) => r.lot.id)
          .toList();
      final p2 = summary.results
          .where((r) => r.winnerId == 'p2')
          .map((r) => r.lot.id)
          .toList();
      run.p1TeamIds
        ..clear()
        ..addAll(p1);
      run.p2TeamIds
        ..clear()
        ..addAll(p2);
      run.p1Gold = engine.bidder('p1').gold;
      run.p2Gold = engine.bidder('p2').gold;
      run.monsterCurrentHp.clear();
      run.mode = widget.isLocalPvp ? RunMode.localPvp : RunMode.ladder;
      run.rivalDraftedIds
        ..clear()
        ..addAll(widget.isLocalPvp ? const <String>[] : p2);
    } else if (summary.mode == AuctionMode.intermission) {
      run.p1Gold = engine.bidder('p1').gold;
      for (final id in summary.wonKeyIds) {
        run.ownedKeyIds.add(id);
        run.missedKeyIds.remove(id);
      }
      for (final id in summary.missedKeyIds) {
        run.missedKeyIds.add(id);
      }
      for (final id in summary.wonRuneIds) {
        final item = widget.gameData.itemsById[id];
        if (item != null) {
          run.applyRune(item);
        }
      }
      for (final id in summary.wonConsumableIds) {
        final item = widget.gameData.itemsById[id];
        if (item != null) {
          widget.runState.applyConsumable(item, widget.gameData);
        }
      }
    } else if (summary.mode == AuctionMode.keyReauction) {
      run.p1Gold = engine.bidder('p1').gold;
      for (final result in summary.results.where((r) => r.lot.isRequiredKey)) {
        if (result.winnerId == 'p1') {
          run.ownedKeyIds.add(result.lot.id);
          run.missedKeyIds.remove(result.lot.id);
        } else {
          run.missedKeyIds.add(result.lot.id);
        }
      }
    }
    if (summary.mode != AuctionMode.pvpBonusLot) {
      run.lastAuctionLog
        ..clear()
        ..addAll(summary.logEntries.map((e) => e.message));
      run.notifyAuctionStateChanged();
    }
    unawaited(
      widget.settingsStore.setHighestBidPaid(
        math.max(widget.settingsStore.highestBidPaid, summary.highestBidPaid),
      ),
    );
    unawaited(
      widget.settingsStore.setRecentAuctionLogs(
        summary.logEntries.map((e) => e.message).toList(),
      ),
    );
    _summary = summary;
    _busy = false;
    _cancelTimer();
  }

  void _showGuide() {
    if (_modalOpen || !mounted) {
      return;
    }
    _modalOpen = true;
    _cancelTimer();
    if (mounted) {
      setState(() {});
    }
    unawaited(
      AuctionGuideDialog.show(
        context,
        activeMode: _guideMode,
        onOpen: () {
          _modalOpen = true;
          _cancelTimer();
        },
        onClose: () {
          if (!mounted) {
            return;
          }
          _modalOpen = false;
          unawaited(widget.settingsStore.setAuctionGuideSeen(true));
          setState(() {});
          _resumeTurn(_flowGeneration);
        },
      ),
    );
  }

  Future<void> _confirmExit() async {
    if (_modalOpen || !mounted) {
      return;
    }
    _modalOpen = true;
    _cancelTimer();
    setState(() {});
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierColor: AppPalette.ink.withValues(alpha: 0.78),
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppPalette.panelBase,
        title: const Text(
          'LEAVE AUCTION?',
          style: TextStyle(
            color: AppPalette.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: const Text(
          'Your current auction will end if you leave.',
          style: TextStyle(color: AppPalette.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('KEEP BIDDING'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('LEAVE'),
          ),
        ],
      ),
    );
    if (!mounted) {
      return;
    }
    _modalOpen = false;
    setState(() {});
    if (shouldExit == true) {
      _routeExit();
    } else {
      _resumeTurn(_flowGeneration);
    }
  }

  void _routeExit() {
    _flowGeneration++;
    _cancelTimer();
    if (widget.onExitToMenu != null) {
      widget.onExitToMenu!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _showFullLog() async {
    _modalOpen = true;
    _cancelTimer();
    await showDialog<void>(
      context: context,
      barrierColor: AppPalette.ink.withValues(alpha: 0.78),
      builder: (c) => AlertDialog(
        backgroundColor: AppPalette.panelBase,
        title: const Text(
          'AUCTION LOG',
          style: TextStyle(color: AppPalette.textPrimary),
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: engine.logEntries
                  .map(
                    (e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        e.message,
                        style: const TextStyle(color: AppPalette.textSecondary),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
    if (!mounted) {
      return;
    }
    _modalOpen = false;
    setState(() {});
    _resumeTurn(_flowGeneration);
  }

  @override
  void dispose() {
    _flowGeneration++;
    _cancelTimer();
    super.dispose();
  }
}

