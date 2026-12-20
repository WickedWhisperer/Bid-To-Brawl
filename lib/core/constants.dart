import 'package:flutter/painting.dart';

abstract final class CombatLayout {
  // Reference virtual canvas (Flame Camera FixedResolutionViewport)
  static const double worldW = 1280.0;
  static const double worldH = 720.0;

  // Feet anchor positions (Anchor.bottomCenter - sprite feet touch exact y!)
  // Staggered classic 3v3 diagonal depth so no monster covers another:
  static const List<(double x, double y, double scale)> playerSlots = [
    (265, 450, 0.86), // Back-top (smaller, further back)
    (365, 520, 0.96), // Mid-front (hero focus)
    (225, 585, 1.04), // Front-bottom (largest, closest)
  ];

  static const List<(double x, double y, double scale)> enemySlots = [
    (1015, 450, 0.86), // Back-top
    (915, 520, 0.96), // Mid-front
    (1055, 585, 1.04), // Front-bottom
  ];

  // Sprite render height before slot scale (keeps all 7 silhouettes balanced)
  static const double baseSpriteHeight = 195.0;

  // Soft ground contact shadow anchored directly at feet (y = 0 local)
  static const double shadowWidthRatio = 0.72;
  static const double shadowHeightRatio = 0.16;
  static const double shadowOpacity = 0.45;

  // HP/Stamina floating bar vertical offset ABOVE sprite top edge
  static const double unitBarClearance = 16.0;
}

abstract final class IdleMotion {
  // Subtle Monster Legends breathing squash-and-stretch + float offset
  static const double breathPeriodSec = 1.95;
  static const double scaleYAmp = 0.032;
  static const double scaleXAmp = 0.018;
  static const double bobPx = 2.5;
  static const double shadowScaleAmp = 0.06;
}

abstract final class CombatTiming {
  // Beat-by-beat timing (~1.15s per single-target attack - readable & punchy!)
  static const double turnIntroPause = 0.28;
  static const double windUpSec = 0.22;
  static const double lungeSec = 0.20;
  static const double hitstopSec = 0.14;
  static const double impactFlashSec = 0.14;
  static const double cameraShakeSec = 0.20;
  static const double recoilSec = 0.24;
  static const double returnSec = 0.30;
  static const double postActionHold = 0.28;

  // AoE / Status / KO / End screens
  static const double aoeCastSec = 0.36;
  static const double statusTickSec = 0.46;
  static const double koCollapseSec = 0.56;
  static const double popupLifeSec = 1.05;
  static const double battleEndDelaySec = 0.85;
}

const double virtualWidth = 1280;
const double virtualHeight = 720;
const Size virtualSize = Size(virtualWidth, virtualHeight);

// Upgraded Monster Legends-inspired royal-indigo, ink, gold & candy tokens
const int colorFrame = 0xFF1D3158;
const int colorFrameDeep = 0xFF14223D;
const int colorFrameLift = 0xFF284375;
const int colorInk = 0xFF09101F;
const int colorGoldRim = 0xFFF7C932;
const int colorActiveGold = 0xFFFFDB4D;
const int colorActiveGoldDeep = 0xFFF2A600;
const int colorPrimaryBlue = 0xFF4EB7FF;
const int colorPrimaryBlueDeep = 0xFF1A7AD9;
const int colorCtaGreen = 0xFF55E066;
const int colorCtaGreenDeep = 0xFF1FB33A;
const int colorDanger = 0xFFFF6961;
const int colorDangerDeep = 0xFFD92B2B;
const int colorTextLight = 0xFFFAFBFD;

const Map<String, int> elementColors = {
  'fire': 0xFFFF6B1A,
  'water': 0xFF22A6F2,
  'nature': 0xFF3CC74B,
  'light': 0xFFFFCE2E,
  'dark': 0xFF8B4CE6,
};

const int startingGold = 1000;
const int auctionTimerSeconds = 15;
const int auctionExtensionSeconds = 5;
const int maxRecentAuctionLogs = 10;
