import 'dart:async';

import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flame/flame.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({
    super.key,
    required this.onComplete,
    this.onFirstInteraction,
  });

  final void Function(
    SettingsStore settings,
    GameData gameData,
    AudioService audio,
  )
  onComplete;
  final VoidCallback? onFirstInteraction;

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  static const _tips = [
    ('coin', 'Tip: Keep 50G reserved per empty slot during the Monster Draft!'),
    ('gavel', 'Tip: Monsters the AI Rival buys return as your Stage 3 squad.'),
    ('key', "Tip: Win all 3 Sanctum Keys to unseal Dreadmonarch's Boss Gate."),
    ('coin', 'Tip: Missed a Key? Clear the Bounty Skirmish (+200G) to rebid.'),
    ('stun', 'Tip: Recovered monsters gain 1 turn of Stun Immunity!'),
    ('shield', 'Tip: CHARGE restores +50 Stamina with zero cooldown.'),
    ('fire', 'Tip: Fire, Nature, and Water counter; Light & Dark deal 1.5x!'),
  ];

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );

  Timer? _tipTimer;
  double _progress = 0;
  int _tipIndex = 0;
  String _step = 'Summoning Monsters...';
  String? _error;
  bool _started = false;
  bool _ready = false;
  bool _completed = false;
  bool _hasKeyArt = false;

  SettingsStore? _settings;
  GameData? _gameData;
  AudioService? _audio;

  @override
  void initState() {
    super.initState();
    _tipTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      if (mounted) {
        setState(() => _tipIndex = (_tipIndex + 1) % _tips.length);
      }
    });
    unawaited(_initialize());
  }

  Future<void> _setProgress(double value, String step) async {
    if (!mounted) {
      return;
    }
    setState(() {
      _progress = value.clamp(0, 1);
      _step = step;
    });
    await Future<void>.delayed(const Duration(milliseconds: 24));
  }

  Future<void> _initialize() async {
    if (_started) {
      return;
    }
    _started = true;
    try {
      await _setProgress(0.05, 'Opening the Bestiarium...');
      final settings = await SettingsStore.create();
      await _setProgress(0.22, 'Summoning Monsters...');
      final gameData = await GameData.load();
      await _setProgress(0.45, 'Painting the Arena...');
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest.listAssets();
      _hasKeyArt = assets.contains('assets/images/loading/key_art.png');
      final images = assets.where(
        (asset) =>
            asset.endsWith('.png') &&
            (asset.startsWith('assets/images/monsters/') ||
                asset.startsWith('assets/images/backgrounds/') ||
                asset.startsWith('assets/images/loading/')),
      );
      for (final asset in images) {
        try {
          await Flame.images.load(asset.substring('assets/images/'.length));
        } on Object catch (_) {}
      }
      final svgAssets = assets
          .where(
            (asset) =>
                asset.startsWith('assets/images/icons/') &&
                asset.endsWith('.svg'),
          )
          .take(12);
      for (final asset in svgAssets) {
        try {
          await SvgAssetLoader(asset).loadBytes(null);
        } on Object catch (_) {}
      }
      if (!mounted) {
        return;
      }
      setState(() {});
      await _setProgress(0.68, 'Tuning Auction Gavel...');
      final audio = AudioService();
      await audio.init(
        settings,
        onProgress: (fraction) {
          if (mounted) {
            setState(() => _progress = 0.68 + fraction * 0.27);
          }
        },
      );
      await _setProgress(1.0, 'Ready for the Brawl!');
      if (!mounted) {
        return;
      }
      _settings = settings;
      _gameData = gameData;
      _audio = audio;
      setState(() => _ready = true);
      unawaited(_pulse.repeat(reverse: true));
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _started = false;
        });
      }
    }
  }

  Future<void> _continueToGame() async {
    if (!_ready || _completed) {
      return;
    }
    final settings = _settings;
    final gameData = _gameData;
    final audio = _audio;
    if (settings == null || gameData == null || audio == null) {
      return;
    }
    _completed = true;
    _pulse.stop();
    unawaited(audio.playSfx(SfxId.uiClick));
    setState(() {});
    await _fade.forward();
    if (!mounted) {
      return;
    }
    widget.onComplete(settings, gameData, audio);
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    _pulse.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: AppPalette.backdrop,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => widget.onFirstInteraction?.call(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _ready && !_completed ? _continueToGame : null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxHeight < 560 || constraints.maxWidth < 1050;
            return Stack(
              fit: StackFit.expand,
              children: [
                if (_hasKeyArt)
                  Image.asset(
                    'assets/images/loading/key_art.png',
                    fit: BoxFit.cover,
                  )
                else
                  const CustomPaint(painter: _RuinsPainter()),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x8809101F),
                        Color(0x0009101F),
                        Color(0xCC09101F),
                      ],
                      stops: [0, 0.46, 1],
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 24 : 54,
                      vertical: compact ? 14 : 26,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _svgBadge('gavel', compact ? 36 : 44),
                            const SizedBox(width: 12),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Stack(
                                  children: [
                                    Text(
                                      'BID TO BRAWL',
                                      style: gameTextStyles.display.copyWith(
                                        fontSize: compact ? 44 : 62,
                                        decoration: TextDecoration.none,
                                        foreground: Paint()
                                          ..style = PaintingStyle.stroke
                                          ..strokeJoin = StrokeJoin.round
                                          ..strokeWidth = 7.5
                                          ..color = AppPalette.ink,
                                      ),
                                    ),
                                    Text(
                                      'BID TO BRAWL',
                                      style: gameTextStyles.display.copyWith(
                                        fontSize: compact ? 44 : 62,
                                        decoration: TextDecoration.none,
                                        color: AppPalette.goldBright,
                                        shadows: const [
                                          Shadow(
                                            color: AppPalette.goldDeep,
                                            offset: Offset(0, 3.5),
                                            blurRadius: 0,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            _svgBadge('key', compact ? 34 : 42),
                          ],
                        ),
                        const Spacer(),
                        if (_error != null) _errorBanner(compact),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          child: _ready
                              ? _tapToContinue(compact)
                              : _progressDock(compact),
                        ),
                        const SizedBox(height: 10),
                        _tipPill(compact),
                      ],
                    ),
                  ),
                ),
                if (_completed)
                  IgnorePointer(
                    child: FadeTransition(
                      opacity: _fade,
                      child: const ColoredBox(color: AppPalette.backdrop),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _svgBadge(String name, double size) => SvgPicture.asset(
    'assets/images/icons/$name.svg',
    width: size,
    height: size,
    placeholderBuilder: (_) => _fallbackIcon(name, size),
    errorBuilder: (_, __, ___) => _fallbackIcon(name, size),
  );

  Widget _fallbackIcon(String name, double size) {
    final icon = switch (name) {
      'key' => Icons.vpn_key_rounded,
      'gavel' => Icons.gavel_rounded,
      'coin' => Icons.monetization_on_rounded,
      'stun' => Icons.bolt_rounded,
      'shield' => Icons.shield_rounded,
      'fire' => Icons.local_fire_department_rounded,
      _ => Icons.stars_rounded,
    };
    return Icon(icon, size: size * 0.85, color: AppPalette.gold);
  }

  Widget _tapToContinue(bool compact) => AnimatedBuilder(
    key: const ValueKey('tap_to_continue'),
    animation: _pulse,
    builder: (context, child) {
      final t = Curves.easeInOut.transform(_pulse.value);
      return Transform.scale(
        scale: 1.0 + t * 0.045,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 28 : 38,
            vertical: compact ? 13 : 16,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppPalette.ctaGoldTop, AppPalette.ctaGoldBot],
            ),
            border: Border.all(color: AppPalette.ink, width: 3),
            boxShadow: [
              const BoxShadow(
                color: AppPalette.ctaGoldLip,
                offset: Offset(0, 4.5),
                blurRadius: 0,
              ),
              BoxShadow(
                color: AppPalette.gold.withValues(alpha: 0.25 + t * 0.40),
                blurRadius: 16 + t * 14,
                spreadRadius: t * 2,
              ),
            ],
          ),
          child: OutlinedText(
            text: 'TAP ANYWHERE TO CONTINUE',
            fontSize: compact ? 18 : 22,
            strokeWidth: 3.0,
            fillColor: AppPalette.textPrimary,
            maxLines: 1,
          ),
        ),
      );
    },
  );

  Widget _progressDock(bool compact) => Container(
    key: const ValueKey('progress_dock'),
    constraints: const BoxConstraints(maxWidth: 740),
    padding: EdgeInsets.all(compact ? 10 : 13),
    decoration: BoxDecoration(
      color: AppPalette.panelBase.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppPalette.gold, width: 2.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0xB3060A14),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: compact ? 26 : 32,
          decoration: BoxDecoration(
            color: AppPalette.panelDeep,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppPalette.ink, width: 3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 260),
                  tween: Tween(begin: 0, end: _progress),
                  builder: (context, value, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: value.clamp(0.0, 1.0),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppPalette.goldBright,
                              AppPalette.ctaGoldBot,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: 5,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x66FFFFFF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                Center(
                  child: OutlinedText(
                    text: '${(_progress * 100).round()}%',
                    fontSize: compact ? 14 : 17,
                    strokeWidth: 2.6,
                    fillColor: AppPalette.textPrimary,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _step,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: gameTextStyles.body.copyWith(
            color: AppPalette.goldBright,
            fontSize: compact ? 12 : 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _tipPill(bool compact) {
    final tip = _tips[_tipIndex];
    return Container(
      constraints: const BoxConstraints(maxWidth: 780),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 18,
        vertical: compact ? 6 : 9,
      ),
      decoration: BoxDecoration(
        color: AppPalette.panelDeep.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.glassRim, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _svgBadge(tip.$1, compact ? 20 : 24),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              tip.$2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: gameTextStyles.body.copyWith(
                fontSize: compact ? 11.5 : 13,
                color: AppPalette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(bool compact) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    constraints: const BoxConstraints(maxWidth: 720),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppPalette.panelBase.withValues(alpha: 0.96),
      border: Border.all(color: AppPalette.ctaRedTop, width: 2.5),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            'The arena could not load: $_error',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: gameTextStyles.body.copyWith(
              color: const Color(0xFFFFD2D0),
              fontSize: compact ? 11.5 : 13,
            ),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: () {
            setState(() {
              _error = null;
              _progress = 0;
            });
            unawaited(_initialize());
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppPalette.ctaRedTop, AppPalette.ctaRedBot],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppPalette.ink, width: 2),
            ),
            child: Text(
              'RETRY',
              style: gameTextStyles.display.copyWith(
                color: AppPalette.textPrimary,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _RuinsPainter extends CustomPainter {
  const _RuinsPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3E9DC7), Color(0xFFFFCF7A), Color(0xFF284375)],
        ).createShader(rect),
    );
    final dust = Paint()..color = const Color(0x99FFE47A);
    for (var i = 0; i < 32; i++) {
      final x = size.width * ((i * 0.618) % 1);
      final y = size.height * ((i * 0.367 + 0.11) % 0.78);
      canvas.drawCircle(Offset(x, y), 1.3 + (i % 3) * 0.6, dust);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
