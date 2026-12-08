import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/match_record.dart';
import 'history_controller.dart';

String _two(int n) => n.toString().padLeft(2, '0');

String _formatDate(DateTime d) =>
    '${d.year}-${_two(d.month)}-${_two(d.day)} ${_two(d.hour)}:${_two(d.minute)}';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyControllerProvider);
    final hasRecords = history.value?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match history'),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            icon: const Icon(Icons.delete_outline),
            onPressed: hasRecords
                ? () => ref.read(historyControllerProvider.notifier).clear()
                : null,
          ),
        ],
      ),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Could not load history: $error')),
        data: (records) => records.isEmpty
            ? const Center(child: Text('No matches yet. Play one!'))
            : ListView.separated(
                itemCount: records.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) => _RecordTile(record: records[i]),
              ),
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record});

  final MatchRecord record;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      isThreeLine: true,
      title: Text(record.resultLabel),
      subtitle: Text(
        '${_formatDate(record.playedAt)} · ${record.rounds} rounds\n'
        'P1: ${record.teamOne.join(', ')}\n'
        'P2: ${record.teamTwo.join(', ')}',
      ),
    );
  }
}
