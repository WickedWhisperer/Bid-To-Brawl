import 'dart:async';
import 'dart:math' as math;

import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:flame/flame.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts_lite.dart';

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
    with SingleTickerProviderStateMixin {
  static const _tips = [
    ('coin', 'Tip: Keep 50G reserved per empty slot during the Monster Draft!'),
    ('gavel', 'Tip: Monsters the AI Rival buys return as your Stage 3 squad.'),
    ('key', "Tip: Win all 3 Sanctum Keys to unseal Dreadmonarch's Boss Gate."),
    (
      'coin',
      'Tip: Missed a Key? Clear the Bounty Skirmish (+200G) to rebid.',
    ),
    ('stun', 'Tip: Recovered monsters gain 1 turn of Stun Immunity!'),
    ('shield', 'Tip: CHARGE restores +50 Stamina with zero cooldown.'),
    (
      'fire',
      'Tip: Fire, Nature, and Water counter; Light & Dark deal 1.5x!',
    ),
  ];
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  Timer? _tipTimer;
  double _progress = 0;
  int _tipIndex = 0;
  String _step = 'Summoning Monsters...';
  String? _error;
  bool _started = false;
  bool _completed = false;
  bool _hasKeyArt = false;

  @override
  void initState() {
    super.initState();
    _tipTimer = Timer.periodic(const Duration(milliseconds: 2400), (_) {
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
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }

  Future<void> _initialize() async {
    if (_started) {
      return;
    }
    _started = true;
    try {
      await _setProgress(0.02, 'Opening the Bestiarium...');
      final settings = await SettingsStore.create();
      await _setProgress(0.20, 'Summoning Monsters...');
      final gameData = await GameData.load();
      await _setProgress(0.42, 'Painting the Arena...');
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
      await _setProgress(0.65, 'Tuning Auction Gavel...');
      final audio = AudioService();
      await audio.init(
        settings,
        onProgress: (fraction) {
          if (mounted) {
            setState(() => _progress = 0.65 + fraction * 0.23);
          }
        },
      );
      await _setProgress(0.88, 'Polishing the Arena...');
      try {
        await GoogleFontsLite.pendingFonts().timeout(
          const Duration(milliseconds: 700),
        );
      } on Object catch (_) {}
      await _setProgress(1, 'Ready for the Brawl!');
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (!mounted) {
        return;
      }
      _completed = true;
      await _fade.forward();
      widget.onComplete(settings, gameData, audio);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _started = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF121826),
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        widget.onFirstInteraction?.call();
      },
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
                      Color(0x7A0E1320),
                      Color(0x000E1320),
                      Color(0xB30E1320),
                    ],
                    stops: [0, .48, 1],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 24 : 54,
                    vertical: compact ? 12 : 28,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _svgBadge('gavel', 42),
                          const SizedBox(width: 12),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Stack(
                                children: [
                                  Text(
                                    'BID TO BRAWL',
                                    style: gameTextStyles.display.copyWith(
                                      fontSize: compact ? 43 : 62,
                                      foreground: Paint()
                                        ..style = PaintingStyle.stroke
                                        ..strokeWidth = 7
                                        ..color = const Color(colorInk),
                                    ),
                                  ),
                                  Text(
                                    'BID TO BRAWL',
                                    style: gameTextStyles.display.copyWith(
                                      fontSize: compact ? 43 : 62,
                                      color: const Color(colorActiveGold),
                                      shadows: const [
                                        Shadow(
                                          color: Color(0xFFF57F17),
                                          offset: Offset(0, 3),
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
                          _svgBadge('key', 40),
                        ],
                      ),
                      const Spacer(),
                      if (_error != null) _errorBanner(compact),
                      _progressDock(compact),
                      const SizedBox(height: 8),
                      _tipPill(compact),
                    ],
                  ),
                ),
              ),
              if (_completed)
                FadeTransition(
                  opacity: _fade,
                  child: const ColoredBox(color: Color(0xFF121826)),
                ),
            ],
          );
        },
      ),
    ),
  );

  Widget _svgBadge(String name, double size) => SvgPicture.asset(
    'assets/images/icons/$name.svg',
    width: size,
    height: size,
    placeholderBuilder: (_) => Text(
      name == 'key' ? '⚿' : '⚒',
      style: TextStyle(
        fontSize: size * .72,
        color: const Color(colorActiveGold),
      ),
    ),
  );

  Widget _progressDock(bool compact) => Container(
    constraints: const BoxConstraints(maxWidth: 760),
    padding: EdgeInsets.all(compact ? 9 : 13),
    decoration: BoxDecoration(
      color: const Color(colorFrame),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(colorGoldRim), width: 2),
      boxShadow: const [
        BoxShadow(
          color: Color(0xA0000000),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: compact ? 25 : 31,
          decoration: BoxDecoration(
            color: const Color(colorInk),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(colorInk), width: 3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 320),
                  tween: Tween(begin: 0, end: _progress),
                  builder: (context, value, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: value,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(colorActiveGold),
                              Color(colorActiveGoldDeep),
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
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: const Color(0x80FFFFFF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                Center(
                  child: Text(
                    '${(_progress * 100).round()}%',
                    style: gameTextStyles.display.copyWith(
                      fontSize: compact ? 15 : 18,
                      color: const Color(colorInk),
                      shadows: const [
                        Shadow(color: Color(0xFFFFFFFF), blurRadius: 1),
                      ],
                    ),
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
            color: const Color(colorGoldRim),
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
      constraints: const BoxConstraints(maxWidth: 800),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 17,
        vertical: compact ? 6 : 9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xD91B2236),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xCCD8C79B)),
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
                fontSize: compact ? 11 : 13,
                color: const Color(0xFFFFF4CE),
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
      color: const Color(0xEE1B2236),
      border: Border.all(color: const Color(colorDanger), width: 2),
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
              fontSize: compact ? 11 : 13,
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
              color: const Color(colorDangerDeep),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'RETRY',
              style: gameTextStyles.display.copyWith(
                color: const Color(0xFFFFFFFF),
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
          colors: [Color(0xFF44A9C7), Color(0xFFFFD184), Color(0xFF9A6B55)],
        ).createShader(rect),
    );
    final cloud = Paint()..color = const Color(0x88FFF5D9);
    for (var i = 0; i < 7; i++) {
      final x = size.width * ((i * .173 + .06) % 1);
      final y = size.height * (.18 + (i % 3) * .095);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: size.width * .15,
          height: size.height * .035,
        ),
        cloud,
      );
    }
    final distant = Paint()..color = const Color(0xAA637B70);
    for (var i = 0; i < 8; i++) {
      final x = size.width * (i / 8);
      canvas.drawRect(
        Rect.fromLTWH(
          x,
          size.height * (.46 + (i % 2) * .05),
          size.width * .032,
          size.height * .25,
        ),
        distant,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          x - 7,
          size.height * (.45 + (i % 2) * .05),
          size.width * .05,
          9,
        ),
        distant,
      );
    }
    final island = Path()
      ..moveTo(size.width * .08, size.height * .76)
      ..quadraticBezierTo(
        size.width * .5,
        size.height * .62,
        size.width * .92,
        size.height * .76,
      )
      ..lineTo(size.width * .78, size.height * .92)
      ..lineTo(size.width * .61, size.height * .97)
      ..lineTo(size.width * .45, size.height * .93)
      ..lineTo(size.width * .27, size.height * .99)
      ..lineTo(size.width * .16, size.height * .88)
      ..close();
    canvas.drawPath(
      island,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7B6B55), Color(0xFF303C3B)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rect),
    );
    final stone = Paint()..color = const Color(0xFFD6B978);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .5, size.height * .77),
        width: size.width * .56,
        height: size.height * .19,
      ),
      stone,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .5, size.height * .75),
        width: size.width * .51,
        height: size.height * .13,
      ),
      Paint()..color = const Color(0xFF697761),
    );
    final arch = Paint()
      ..color = const Color(0xFFFFD85E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(7.0, size.width * .008);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * .5, size.height * .69),
        width: size.width * .24,
        height: size.height * .43,
      ),
      math.pi,
      math.pi,
      false,
      arch,
    );
    final dust = Paint()..color = const Color(0x99FFF1A8);
    for (var i = 0; i < 36; i++) {
      final x = size.width * ((i * .618) % 1);
      final y = size.height * ((i * .367 + .11) % .78);
      canvas.drawCircle(Offset(x, y), 1.2 + (i % 3) * .55, dust);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
