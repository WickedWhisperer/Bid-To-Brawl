import 'package:shared_preferences/shared_preferences.dart';

/// Where the match history is kept. Tests use [MemoryHistoryStorage].
abstract class HistoryStorage {
  Future<List<String>> load();
  Future<void> save(List<String> items);
}

/// Saves on the device using shared_preferences.
class PrefsHistoryStorage implements HistoryStorage {
  static const _key = 'match_history';
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  @override
  Future<List<String>> load() async =>
      await _prefs.getStringList(_key) ?? <String>[];

  @override
  Future<void> save(List<String> items) => _prefs.setStringList(_key, items);
}

/// Keeps the history in memory only. Used in tests.
class MemoryHistoryStorage implements HistoryStorage {
  MemoryHistoryStorage([List<String> items = const []])
    : _items = List<String>.of(items);

  List<String> _items;

  @override
  Future<List<String>> load() async => List<String>.of(_items);

  @override
  Future<void> save(List<String> items) async {
    _items = List<String>.of(items);
  }
}
