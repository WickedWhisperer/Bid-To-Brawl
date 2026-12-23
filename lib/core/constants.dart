import 'package:bid_to_brawl/core/palette.dart';

abstract final class CombatLayout {
  // Reference virtual canvas (Flame Camera FixedResolutionViewport)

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

  // Soft ground contact shadow anchored directly at feet (y = 0 local)
  static const double shadowWidthRatio = 0.72;
  static const double shadowHeightRatio = 0.16;
  static const double shadowOpacity = 0.45;

}

abstract final class IdleMotion {
  // Subtle Monster Legends breathing squash-and-stretch + float offset
  static const double breathPeriodSec = 1.95;
  static const double scaleYAmp = 0.040;
  static const double scaleXAmp = 0.022;
  static const double bobPx = 2.5;
  static const double groundBobPx = 1.2;
  static const double shadowScaleAmp = 0.06;
  static const double flyingLiftPx = 14.0;
  static const double flyingBobPx = 9.0;
  static const double flyingScaleYAmp = 0.025;
  static const double flyingScaleXAmp = 0.015;
}

abstract final class CombatTiming {
  // Beat-by-beat timing (~1.15s per single-target attack - readable & punchy!)
  static const double windUpSec = 0.18;
  static const double lungeSec = 0.24;
  static const double hitstopSec = 0.12;
  static const double impactFlashSec = 0.14;
  static const double recoilSec = 0.36;
  static const double returnSec = 0.34;

  // AoE / Status / KO / End screens
  static const double castSec = 0.56;
  static const double koCollapseSec = 0.56;
  static const double popupLifeSec = 1.05;
}

const double virtualWidth = 1280;
const double virtualHeight = 720;

// Upgraded Monster Legends-inspired royal-indigo, ink, gold & candy tokens
const int colorFrame = GamePalette.frame;
const int colorFrameDeep = GamePalette.frameDeep;
const int colorFrameLift = GamePalette.frameLift;
const int colorInk = GamePalette.ink;
const int colorGoldRim = GamePalette.goldRim;
const int colorActiveGold = GamePalette.gold;
const int colorActiveGoldDeep = GamePalette.goldDeep;
const int colorPrimaryBlue = GamePalette.blue;
const int colorPrimaryBlueDeep = GamePalette.blueDeep;
const int colorCtaGreen = GamePalette.green;
const int colorCtaGreenDeep = GamePalette.greenDeep;
const int colorDanger = GamePalette.danger;
const int colorDangerDeep = GamePalette.dangerDeep;
const int colorTextLight = GamePalette.text;


