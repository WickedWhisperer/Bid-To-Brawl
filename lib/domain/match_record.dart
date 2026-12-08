/// One finished match, as saved in the history.
class MatchRecord {
  const MatchRecord({
    required this.playedAt,
    required this.winner,
    required this.rounds,
    required this.teamOne,
    required this.teamTwo,
  });

  final DateTime playedAt;

  /// 0 or 1, or null for a draw.
  final int? winner;
  final int rounds;

  /// Character names for each player's team.
  final List<String> teamOne;
  final List<String> teamTwo;

  String get resultLabel =>
      winner == null ? 'Draw' : 'Player ${winner! + 1} won';

  Map<String, dynamic> toJson() => {
    'playedAt': playedAt.toIso8601String(),
    'winner': winner,
    'rounds': rounds,
    'teamOne': teamOne,
    'teamTwo': teamTwo,
  };

  factory MatchRecord.fromJson(Map<String, dynamic> json) => MatchRecord(
    playedAt: DateTime.parse(json['playedAt'] as String),
    winner: json['winner'] as int?,
    rounds: json['rounds'] as int,
    teamOne: List<String>.from(json['teamOne'] as List),
    teamTwo: List<String>.from(json['teamTwo'] as List),
  );
}
