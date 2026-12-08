import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/data/history_storage.dart';
import 'package:bid_to_brawl/domain/match_record.dart';
import 'package:bid_to_brawl/features/history/history_controller.dart';

MatchRecord record(int n) => MatchRecord(
  playedAt: DateTime(2026, 12, 8, 10, n % 60),
  winner: 0,
  rounds: n,
  teamOne: const ['A', 'B', 'C'],
  teamTwo: const ['D', 'E', 'F'],
);

ProviderContainer containerWith(MemoryHistoryStorage storage) {
  final container = ProviderContainer(
    overrides: [historyStorageProvider.overrideWithValue(storage)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('new matches go first and are saved', () async {
    final storage = MemoryHistoryStorage();
    final container = containerWith(storage);
    await container.read(historyControllerProvider.future);
    final controller = container.read(historyControllerProvider.notifier);

    await controller.add(record(1));
    await controller.add(record(2));

    final list = container.read(historyControllerProvider).requireValue;
    expect(list.map((r) => r.rounds), [2, 1]);
    expect((await storage.load()).length, 2);
  });

  test('saved matches are loaded again later', () async {
    final storage = MemoryHistoryStorage();
    final first = containerWith(storage);
    await first.read(historyControllerProvider.future);
    await first.read(historyControllerProvider.notifier).add(record(5));

    final second = containerWith(storage);
    final loaded = await second.read(historyControllerProvider.future);
    expect(loaded.length, 1);
    expect(loaded.first.rounds, 5);
  });

  test('only the newest 20 matches are kept', () async {
    final container = containerWith(MemoryHistoryStorage());
    await container.read(historyControllerProvider.future);
    final controller = container.read(historyControllerProvider.notifier);

    for (var i = 1; i <= 25; i++) {
      await controller.add(record(i));
    }

    final list = container.read(historyControllerProvider).requireValue;
    expect(list.length, HistoryController.maxRecords);
    expect(list.first.rounds, 25);
  });

  test('clear empties the history and the storage', () async {
    final storage = MemoryHistoryStorage();
    final container = containerWith(storage);
    await container.read(historyControllerProvider.future);
    final controller = container.read(historyControllerProvider.notifier);

    await controller.add(record(1));
    await controller.clear();

    expect(container.read(historyControllerProvider).requireValue, isEmpty);
    expect(await storage.load(), isEmpty);
  });

  test('an unreadable saved entry is skipped, not fatal', () async {
    final container = containerWith(MemoryHistoryStorage(['not json']));
    final loaded = await container.read(historyControllerProvider.future);
    expect(loaded, isEmpty);
  });
}
