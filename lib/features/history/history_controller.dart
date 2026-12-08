import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/history_storage.dart';
import '../../domain/match_record.dart';

/// Tests override this with [MemoryHistoryStorage].
final historyStorageProvider = Provider<HistoryStorage>(
  (ref) => PrefsHistoryStorage(),
);

/// The saved matches, newest first. Loads from storage when first used.
class HistoryController extends AsyncNotifier<List<MatchRecord>> {
  static const maxRecords = 20;

  HistoryStorage get _storage => ref.read(historyStorageProvider);

  @override
  Future<List<MatchRecord>> build() async {
    final saved = await _storage.load();
    final records = <MatchRecord>[];
    for (final text in saved) {
      try {
        records.add(
          MatchRecord.fromJson(jsonDecode(text) as Map<String, dynamic>),
        );
      } catch (e) {
        // One damaged entry should not lose the whole history.
        debugPrint('Skipping unreadable history entry: $e');
      }
    }
    return records;
  }

  Future<void> add(MatchRecord record) async {
    final current = await future; // wait until the history has loaded
    final updated = [record, ...current].take(maxRecords).toList();
    state = AsyncData(updated);
    await _save(updated);
  }

  Future<void> clear() async {
    state = const AsyncData(<MatchRecord>[]);
    await _save(const []);
  }

  Future<void> _save(List<MatchRecord> records) async {
    try {
      await _storage.save([for (final r in records) jsonEncode(r.toJson())]);
    } catch (e) {
      // A storage problem should never crash the game.
      debugPrint('Could not save history: $e');
    }
  }
}

final historyControllerProvider =
    AsyncNotifierProvider<HistoryController, List<MatchRecord>>(
      HistoryController.new,
    );
