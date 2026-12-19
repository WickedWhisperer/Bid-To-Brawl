import 'package:shared_preferences/shared_preferences.dart';

class SettingsStore {
  SettingsStore._(this._preferences);

  final SharedPreferencesWithCache _preferences;

  static Future<SettingsStore> create() async {
    final preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {
          'musicVol',
          'sfxVol',
          'auctionTimerEnabled',
          'bossUnlocked',
          'ladderWins',
          'pvpPlayed',
          'highestBidPaid',
          'recentAuctionLogs',
          'auctionGuideSeen',
        },
      ),
    );
    return SettingsStore._(preferences);
  }

  double get musicVol => _preferences.getDouble('musicVol') ?? 0.5;
  Future<void> setMusicVol(double value) =>
      _preferences.setDouble('musicVol', value);

  double get sfxVol => _preferences.getDouble('sfxVol') ?? 0.85;
  Future<void> setSfxVol(double value) =>
      _preferences.setDouble('sfxVol', value);

  bool get auctionTimerEnabled =>
      _preferences.getBool('auctionTimerEnabled') ?? true;
  Future<void> setAuctionTimerEnabled(bool value) =>
      _preferences.setBool('auctionTimerEnabled', value);

  bool get auctionGuideSeen =>
      _preferences.getBool('auctionGuideSeen') ?? false;
  Future<void> setAuctionGuideSeen(bool value) =>
      _preferences.setBool('auctionGuideSeen', value);

  bool get bossUnlocked => _preferences.getBool('bossUnlocked') ?? false;
  Future<void> setBossUnlocked(bool value) =>
      _preferences.setBool('bossUnlocked', value);

  int get ladderWins => _preferences.getInt('ladderWins') ?? 0;
  Future<void> setLadderWins(int value) =>
      _preferences.setInt('ladderWins', value);

  int get pvpPlayed => _preferences.getInt('pvpPlayed') ?? 0;
  Future<void> setPvpPlayed(int value) =>
      _preferences.setInt('pvpPlayed', value);

  int get highestBidPaid => _preferences.getInt('highestBidPaid') ?? 0;
  Future<void> setHighestBidPaid(int value) =>
      _preferences.setInt('highestBidPaid', value);

  List<String> get recentAuctionLogs =>
      (_preferences.getStringList('recentAuctionLogs') ?? const []).reversed
          .take(10)
          .toList()
          .reversed
          .toList();

  Future<void> setRecentAuctionLogs(List<String> logs) =>
      _preferences.setStringList(
        'recentAuctionLogs',
        logs
            .skip(logs.length > 10 ? logs.length - 10 : 0)
            .toList(growable: false),
      );
}
