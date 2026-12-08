import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/domain/match_record.dart';

void main() {
  test('a record survives a JSON round trip', () {
    final record = MatchRecord(
      playedAt: DateTime(2026, 12, 8, 14, 30),
      winner: 1,
      rounds: 7,
      teamOne: const ['Emberwolf', 'Solace', 'Quarry'],
      teamTwo: const ['Nightjar', 'Hexline', 'Tidebreaker'],
    );

    final copy = MatchRecord.fromJson(record.toJson());

    expect(copy.playedAt, record.playedAt);
    expect(copy.winner, 1);
    expect(copy.rounds, 7);
    expect(copy.teamOne, record.teamOne);
    expect(copy.teamTwo, record.teamTwo);
  });

  test('a draw has no winner and says so', () {
    final record = MatchRecord(
      playedAt: DateTime(2026, 12, 8),
      winner: null,
      rounds: 20,
      teamOne: const ['A'],
      teamTwo: const ['B'],
    );
    final copy = MatchRecord.fromJson(record.toJson());
    expect(copy.winner, isNull);
    expect(copy.resultLabel, 'Draw');
  });
}
