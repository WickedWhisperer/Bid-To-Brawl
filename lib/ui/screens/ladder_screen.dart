import 'dart:async';

import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/data/models/stage_def.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/ui/overlays/auction_guide_dialogue.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class LadderScreen extends StatefulWidget {
  const LadderScreen({
    super.key,
    required this.gameData,
    required this.runState,
    required this.settingsStore,
    required this.audioService,
    required this.onFightStage,
    required this.onStartBountySkirmish,
    required this.onHome,
  });

  final GameData gameData;
  final RunState runState;
  final SettingsStore settingsStore;
  final AudioService audioService;
  final ValueChanged<int> onFightStage;
  final ValueChanged<String> onStartBountySkirmish;
  final VoidCallback onHome;

  @override
  State<LadderScreen> createState() => _LadderScreenState();
}

class _LadderScreenState extends State<LadderScreen> {
  late int _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.runState.stageIndex.clamp(0, 3);
    unawaited(widget.audioService.playMusic(MusicTrack.menu));
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) {
        widget.onHome();
      }
    },
    child: Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 560;
            final run = widget.runState;
            final selected = widget.gameData.getStage(_selected);
            return Stack(
              fit: StackFit.expand,
              children: [
                const _MapSky(),
                Column(
                  children: [
                    _header(compact),
                    Expanded(child: _map()),
                    _dock(compact, selected),
                  ],
                ),
                if (run.missedKeyIds.isNotEmpty)
                  Positioned(
                    top: 76,
                    right: 10,
                    child: _pill('⚔ BOUNTY +200G'),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _header(bool compact) {
    final run = widget.runState;
    return SizedBox(
      height: compact ? 50 : 62,
      child: Row(
        children: [
          IconButton(
            onPressed: widget.onHome,
            icon: const Icon(Icons.home, color: Colors.white),
          ),
          OutlinedText(text: 'ADVENTURE LADDER', fontSize: compact ? 18 : 23),
          const Spacer(),
          _pill('◉ ${run.p1Gold}G'),
          const SizedBox(width: 8),
          _pill('KEYS ${run.ownedKeyIds.length}/3'),
          const SizedBox(width: 6),
          TextButton(
            onPressed: () => AuctionGuideDialog.show(
              context,
              activeMode: AuctionGuideMode.ladderGate,
            ),
            child: const Text('?', style: TextStyle(fontSize: 20)),
          ),
          IconButton(
            onPressed: _settings,
            icon: const Icon(Icons.settings, color: Colors.white),
          ),
          if (kDebugMode)
            TextButton(
              onPressed: _dev,
              child: const Text('DEV', style: TextStyle(color: Colors.amber)),
            ),
        ],
      ),
    );
  }

  Widget _map() => LayoutBuilder(
    builder: (context, box) => Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _MapPainter(cleared: widget.runState.clearedStages),
          ),
        ),
        for (var i = 0; i < 4; i++)
          Positioned(
            left: box.maxWidth * (.035 + i * .235),
            top: box.maxHeight * (i == 3 ? .34 : .48),
            child: _node(i),
          ),
        Positioned(
          left: box.maxWidth * .655,
          top: box.maxHeight * .30,
          child: _gate(),
        ),
        if (widget.runState.missedKeyIds.isNotEmpty)
          Positioned(
            left: box.maxWidth * .41,
            bottom: 4,
            child: Wrap(
              spacing: 4,
              children: widget.runState.missedKeyIds
                  .map(
                    (id) => ActionChip(
                      avatar: const Icon(Icons.gavel, size: 16),
                      label: Text(widget.gameData.getItem(id).name),
                      onPressed: () => widget.onStartBountySkirmish(id),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    ),
  );

  Widget _node(int index) {
    final stage = widget.gameData.getStage(index);
    final run = widget.runState;
    final cleared = run.clearedStages.contains(index);
    final unlocked =
        (index == 0 || run.clearedStages.contains(index - 1)) &&
        (index != 3 || run.hasAllKeys);
    return GestureDetector(
      onTap: () => setState(() => _selected = index),
      child: Container(
        width: index == 3 ? 108 : 96,
        height: index == 3 ? 88 : 74,
        decoration: BoxDecoration(
          color: unlocked ? const Color(0xff526054) : const Color(0xff283246),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: cleared ? const Color(0xffffd54f) : Colors.white70,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: cleared
                  ? const Color(0x99ffd54f)
                  : const Color(0x44000000),
              blurRadius: cleared ? 16 : 5,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (index == 3)
              const Icon(Icons.castle, color: Color(0xffffd54f), size: 19),
            Icon(
              !unlocked
                  ? Icons.lock
                  : cleared
                  ? Icons.star
                  : Icons.landscape,
              color: cleared ? const Color(0xffffd54f) : Colors.white,
            ),
            Text(
              'S${index + 1} ${stage.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (index == 2 && widget.runState.rivalDraftedIds.isNotEmpty)
              const Text(
                'RIVAL SQUAD',
                style: TextStyle(color: Colors.amber, fontSize: 8),
              ),
          ],
        ),
      ),
    );
  }

  Widget _gate() {
    final run = widget.runState;
    const ids = ['ember_key', 'tide_key', 'dawn_key'];
    return GestureDetector(
      onTap: () => AuctionGuideDialog.show(
        context,
        activeMode: AuctionGuideMode.ladderGate,
      ),
      child: Container(
        width: 76,
        height: 92,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: const Color(0xee182236),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(38),
            bottom: Radius.circular(8),
          ),
          border: Border.all(
            color: run.hasAllKeys
                ? const Color(0xffffd54f)
                : const Color(0xff8a7480),
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: run.hasAllKeys
                  ? const Color(0x99ffd54f)
                  : const Color(0x55000000),
              blurRadius: 14,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'SANCTUM',
              style: TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: ids
                  .map(
                    (id) => ElementBadge.icon(
                      GameIconId.key,
                      size: 15,
                      monochromeColor: run.ownedKeyIds.contains(id)
                          ? const Color(0xffffd54f)
                          : const Color(0xff686b76),
                    ),
                  )
                  .toList(),
            ),
            if (run.hasAllKeys)
              const Text(
                'UNSEALED!',
                style: TextStyle(
                  color: Color(0xffffd54f),
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dock(bool compact, StageDef stage) {
    final run = widget.runState;
    final missing = RunState.requiredKeyIds.difference(run.ownedKeyIds);
    final canFight =
        (_selected == 0 || run.clearedStages.contains(_selected - 1)) &&
        (!stage.isBossStage || run.hasAllKeys);
    return Container(
      height: compact ? 124 : 140,
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xee182236),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xffd8c79b)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              // ignore: lines_longer_than_80_chars
              'SQUAD  ${run.p1TeamIds.map((id) => widget.gameData.monstersById[id]?.name ?? id).join(' · ')}\n'
              'HP  ${run.p1TeamIds.map((id) {
                final m = widget.gameData.monstersById[id]!;
                final hp = run.monsterCurrentHp[id] ?? m.hp;
                return hp <= 0 ? 'KO' : '$hp/${m.hp}';
              }).join(' · ')}\n'
              'RUNES  ${run.activeRunes.map((r) => r.name).join(' · ')}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  stage.name.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xffffd54f),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  stage.backgroundId.replaceAll('_', ' ').toUpperCase(),
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
                Text(
                  stage.isBossStage
                      ? 'FINAL BOSS'
                      : '${stage.goldReward}G + ${stage.bonusGold}G NO-KO',
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GlossyButton.gold(
                  label: stage.isBossStage ? 'ENTER BOSS' : 'FIGHT STAGE',
                  minHeight: 48,
                  enabled: canFight,
                  onPressed: () => widget.onFightStage(_selected),
                ),
                if (stage.isBossStage && missing.isNotEmpty)
                  Text(
                    // ignore: lines_longer_than_80_chars
                    'Need: ${missing.map((id) => widget.gameData.getItem(id).name).join(', ')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 9),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xdd182236),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xffd8c79b)),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Color(0xffffd54f),
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    ),
  );

  Future<void> _settings() => showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, refresh) => AlertDialog(
        backgroundColor: const Color(0xff1b2236),
        title: const Text('SETTINGS', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _settingSlider(
              'MUSIC',
              widget.settingsStore.musicVol,
              widget.audioService.setMusicVolume,
            ),
            _settingSlider(
              'SFX',
              widget.settingsStore.sfxVol,
              widget.audioService.setSfxVolume,
            ),
            SwitchListTile(
              title: const Text(
                'Auction timer',
                style: TextStyle(color: Colors.white),
              ),
              value: widget.settingsStore.auctionTimerEnabled,
              onChanged: (value) {
                unawaited(widget.settingsStore.setAuctionTimerEnabled(value));
                refresh(() {});
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('DONE'),
          ),
        ],
      ),
    ),
  );

  Widget _settingSlider(
    String label,
    double initial,
    ValueChanged<double> change,
  ) => Row(
    children: [
      SizedBox(
        width: 62,
        child: Text(label, style: const TextStyle(color: Colors.white)),
      ),
      Expanded(
        child: Slider(value: initial.clamp(0, 1), onChanged: change),
      ),
    ],
  );

  Future<void> _dev() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xff1b2236),
    builder: (context) => Wrap(
      children: [
        ListTile(
          title: const Text('+500G', style: TextStyle(color: Colors.white)),
          onTap: () {
            widget.runState.p1Gold += 500;
            setState(() {});
            Navigator.pop(context);
          },
        ),
        ListTile(
          title: const Text(
            'Unlock All 3 Keys',
            style: TextStyle(color: Colors.white),
          ),
          onTap: () {
            widget.runState.ownedKeyIds.addAll(RunState.requiredKeyIds);
            setState(() {});
            Navigator.pop(context);
          },
        ),
        ListTile(
          title: const Text(
            'Full Heal Squad',
            style: TextStyle(color: Colors.white),
          ),
          onTap: () {
            for (final id in widget.runState.p1TeamIds) {
              widget.runState.monsterCurrentHp.remove(id);
            }
            setState(() {});
            Navigator.pop(context);
          },
        ),
      ],
    ),
  );
}

class _MapSky extends StatelessWidget {
  const _MapSky();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xff4c9bd1), Color(0xffb8d5c4), Color(0xff394257)],
      ),
    ),
  );
}

class _MapPainter extends CustomPainter {
  _MapPainter({required this.cleared});
  final Set<int> cleared;

  @override
  void paint(Canvas canvas, Size size) {
    final island = Paint()..color = const Color(0x99303d48);
    for (var i = 0; i < 5; i++) {
      final x = size.width * (.08 + i * .205);
      final y = size.height * (.72 + (i.isEven ? .03 : -.02));
      final rock = Path()
        ..moveTo(x - 46, y)
        ..lineTo(x - 28, y - 14)
        ..lineTo(x - 9, y - 10)
        ..lineTo(x + 6, y - 19)
        ..lineTo(x + 40, y - 2)
        ..lineTo(x + 30, y + 8)
        ..lineTo(x - 28, y + 8)
        ..close();
      canvas.drawPath(rock, island);
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (var i = 0; i < 3; i++) {
      paint.color = cleared.contains(i)
          ? const Color(0xffffd54f)
          : const Color(0xff59677a);
      final path = Path()
        ..moveTo(size.width * (.12 + i * .235), size.height * .58)
        ..quadraticBezierTo(
          size.width * (.22 + i * .235),
          size.height * .36,
          size.width * (.35 + i * .235),
          size.height * .58,
        );
      final metric = path.computeMetrics().first;
      for (var distance = 0.0; distance < metric.length; distance += 16) {
        final tangent = metric.getTangentForOffset(distance);
        if (tangent != null) {
          canvas.drawCircle(tangent.position, 2.5, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) => oldDelegate.cleared != cleared;
}
