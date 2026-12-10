import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/match_record.dart';
import 'history_controller.dart';

String _two(int n) => n.toString().padLeft(2, '0');

String _formatDate(DateTime d) =>
    '${d.year}-${_two(d.month)}-${_two(d.day)} ${_two(d.hour)}:${_two(d.minute)}';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _filter = 'All';
  String _dateFilter = 'All time';
  String _query = '';
  bool _oldestFirst = false;

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear match history?'),
        content: const Text('This will permanently remove all saved match records from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('CLEAR HISTORY'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(historyControllerProvider.notifier).clear();
    }
  }

  List<MatchRecord> _filtered(List<MatchRecord> records) {
    final resultFiltered = switch (_filter) {
      'Player 1' => records.where((record) => record.winner == 0).toList(),
      'Player 2' => records.where((record) => record.winner == 1).toList(),
      'Draws' => records.where((record) => record.winner == null).toList(),
      _ => records.toList(),
    };

    final now = DateTime.now();
    final cutoff = switch (_dateFilter) {
      'Last 7 days' => now.subtract(const Duration(days: 7)),
      'Last 30 days' => now.subtract(const Duration(days: 30)),
      _ => null,
    };
    final dateFiltered = cutoff == null
        ? resultFiltered
        : resultFiltered.where((record) => !record.playedAt.isBefore(cutoff)).toList();

    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return dateFiltered;
    return dateFiltered.where((record) {
      final teamNames = [...record.teamOne, ...record.teamTwo].join(' ');
      return teamNames.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyControllerProvider);
    final records = history.value ?? const <MatchRecord>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match history'),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            icon: const Icon(Icons.delete_outline),
            onPressed: records.isNotEmpty ? () => _confirmClear(context) : null,
          ),
        ],
      ),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Could not load history: $error')),
        data: (items) => items.isEmpty
            ? const Center(child: Text('No matches yet. Play one!'))
            : _buildHistory(context, items),
      ),
    );
  }

  Widget _buildHistory(BuildContext context, List<MatchRecord> items) {
    final visibleRecords = _filtered(items)
      ..sort((a, b) => _oldestFirst
          ? a.playedAt.compareTo(b.playedAt)
          : b.playedAt.compareTo(a.playedAt));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _HistorySummary(records: items),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            labelText: 'Search monsters',
            hintText: 'Enter a monster name',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 16),
        Text(
          'FILTER RESULTS',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                letterSpacing: 1.2,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final filter in const ['All', 'Player 1', 'Player 2', 'Draws'])
              ChoiceChip(
                label: Text(filter),
                selected: _filter == filter,
                onSelected: (_) => setState(() => _filter = filter),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'DATE RANGE',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                letterSpacing: 1.2,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final range in const ['All time', 'Last 7 days', 'Last 30 days'])
              ChoiceChip(
                label: Text(range),
                selected: _dateFilter == range,
                onSelected: (_) => setState(() => _dateFilter = range),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'RECENT MATCHES',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() => _oldestFirst = !_oldestFirst),
              icon: Icon(_oldestFirst ? Icons.arrow_upward : Icons.arrow_downward),
              label: Text(_oldestFirst ? 'Oldest first' : 'Newest first'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (visibleRecords.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                _query.trim().isNotEmpty
                    ? 'No matches found for that monster.'
                    : _dateFilter != 'All time'
                        ? 'No matches in this date range.'
                        : 'No matches for this filter.',
              ),
            ),
          )
        else
          for (var i = 0; i < visibleRecords.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _RecordTile(record: visibleRecords[i]),
          ],
      ],
    );
  }
}

class _HistorySummary extends StatelessWidget {
  const _HistorySummary({required this.records});

  final List<MatchRecord> records;

  @override
  Widget build(BuildContext context) {
    final playerOneWins = records.where((r) => r.winner == 0).length;
    final playerTwoWins = records.where((r) => r.winner == 1).length;
    final draws = records.where((r) => r.winner == null).length;
    final total = records.length;
    final playerOneRate = total == 0 ? 0 : (playerOneWins / total * 100).round();
    final playerTwoRate = total == 0 ? 0 : (playerTwoWins / total * 100).round();
    final averageRounds = total == 0
        ? 0.0
        : records.fold<int>(0, (sum, record) => sum + record.rounds) / total;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MATCH RECORD',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatValue(
                    label: 'PLAYED',
                    value: records.length.toString(),
                    icon: Icons.sports_martial_arts_rounded,
                  ),
                ),
                Expanded(
                  child: _StatValue(
                    label: 'PLAYER 1',
                    value: playerOneWins.toString(),
                    icon: Icons.looks_one_rounded,
                  ),
                ),
                Expanded(
                  child: _StatValue(
                    label: 'PLAYER 2',
                    value: playerTwoWins.toString(),
                    icon: Icons.looks_two_rounded,
                  ),
                ),
                Expanded(
                  child: _StatValue(
                    label: 'DRAWS',
                    value: draws.toString(),
                    icon: Icons.handshake_outlined,
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            Text(
              'MATCH INSIGHTS',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatValue(
                    label: 'P1 WIN RATE',
                    value: '$playerOneRate%',
                    icon: Icons.trending_up_rounded,
                  ),
                ),
                Expanded(
                  child: _StatValue(
                    label: 'P2 WIN RATE',
                    value: '$playerTwoRate%',
                    icon: Icons.trending_up_rounded,
                  ),
                ),
                Expanded(
                  child: _StatValue(
                    label: 'AVG ROUNDS',
                    value: averageRounds.toStringAsFixed(1),
                    icon: Icons.timer_outlined,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatValue extends StatelessWidget {
  const _StatValue({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Icon(icon, size: 19, color: colors.secondary),
        const SizedBox(height: 5),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontSize: 9,
                letterSpacing: 0.4,
              ),
        ),
      ],
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record});

  final MatchRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final resultColor = record.winner == null
        ? colors.secondary
        : colors.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    record.resultLabel,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: resultColor,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Text(
                  '${record.rounds} rounds',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _formatDate(record.playedAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
            const Divider(height: 18),
            Text('P1  ${record.teamOne.join(' · ')}'),
            const SizedBox(height: 4),
            Text('P2  ${record.teamTwo.join(' · ')}'),
          ],
        ),
      ),
    );
  }
}
