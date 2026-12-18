import 'package:flutter/painting.dart';

const double virtualWidth = 1280;
const double virtualHeight = 720;
const Size virtualSize = Size(virtualWidth, virtualHeight);

const int colorFrame = 0xFF1B2236;
const int colorInk = 0xFF0E1320;
const int colorGoldRim = 0xFFD8C79B;
const int colorActiveGold = 0xFFFFD54F;
const int colorActiveGoldDeep = 0xFFF57F17;
const int colorPrimaryBlue = 0xFF29B6F6;
const int colorPrimaryBlueDeep = 0xFF0277BD;
const int colorDanger = 0xFFEF5350;
const int colorDangerDeep = 0xFFB71C1C;

const Map<String, int> elementColors = {
  'fire': 0xFFE65100,
  'water': 0xFF0277BD,
  'nature': 0xFF2E7D32,
  'light': 0xFFF9A825,
  'dark': 0xFF4A148C,
};

const int startingGold = 1000;
const int auctionTimerSeconds = 15;
const int auctionExtensionSeconds = 5;
const int maxRecentAuctionLogs = 10;
