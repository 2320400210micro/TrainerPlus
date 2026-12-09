import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../run/run_math.dart';
import '../score/run_score.dart';
import 'history_controller.dart';
import 'run_labels.dart';
import 'run_record.dart';

String formatDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Koşu geçmişi')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Geçmiş yüklenemedi: $e')),
        data: (records) {
          if (records.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Henüz kayıtlı koşu yok. İlk koşunu bitirince burada görünecek.'),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _WeekSummary(records: records),
              const SizedBox(height: 8),
              for (final r in records) _RunTile(record: r),
            ],
          );
        },
      ),
    );
  }
}

class _WeekSummary extends StatelessWidget {
  const _WeekSummary({required this.records});

  final List<RunRecord> records;

  @override
  Widget build(BuildContext context) {
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final week = records.where((r) => r.startedAt.isAfter(weekAgo)).toList();
    final seconds = week.fold<int>(0, (s, r) => s + r.durationSeconds);
    final meters = week.fold<double>(0, (s, r) => s + r.distanceMeters);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Son 7 gün', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '${week.length} koşu · ${formatDuration(seconds)} · '
              '${(meters / 1000).toStringAsFixed(2)} km',
            ),
          ],
        ),
      ),
    );
  }
}

class _RunTile extends StatelessWidget {
  const _RunTile({required this.record});

  final RunRecord record;

  @override
  Widget build(BuildContext context) {
    final title = record.isPlanned
        ? '${record.week}. hafta · ${record.day}. antrenman'
        : 'Serbest koşu';
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Text('${record.score}')),
        title: Text(title),
        subtitle: Text(
          '${formatDate(record.startedAt)}\n'
          '${formatDuration(record.durationSeconds)} · '
          '${(record.distanceMeters / 1000).toStringAsFixed(2)} km'
          '${record.note.isEmpty ? '' : '\n${record.note}'}',
        ),
        isThreeLine: true,
        trailing: Icon(record.mood.icon),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => RunDetailScreen(recordId: record.id)),
        ),
      ),
    );
  }
}

class RunDetailScreen extends ConsumerStatefulWidget {
  const RunDetailScreen({super.key, required this.recordId});

  final String recordId;

  @override
  ConsumerState<RunDetailScreen> createState() => _RunDetailScreenState();
}

class _RunDetailScreenState extends ConsumerState<RunDetailScreen> {
  final _note = TextEditingController();
  RunMood _mood = RunMood.good;
  bool _filled = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(historyProvider).valueOrNull ?? const <RunRecord>[];
    final matches = records.where((r) => r.id == widget.recordId);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Kayıt bulunamadı.')),
      );
    }
    final r = matches.first;
    if (!_filled) {
      _filled = true;
      _note.text = r.note;
      _mood = r.mood;
    }
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(formatDate(r.startedAt)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Sil',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Bu koşu silinsin mi?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Vazgeç'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Sil'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                await ref.read(historyProvider.notifier).remove(r.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: Text('${r.score}', style: textTheme.displayLarge)),
          Center(child: Text(RunScore.label(r.score), style: textTheme.titleLarge)),
          const SizedBox(height: 16),
          Text('Süre: ${formatDuration(r.durationSeconds)}'),
          Text('Mesafe: ${(r.distanceMeters / 1000).toStringAsFixed(2)} km'),
          Text('Tempo: ${formatPace(r.distanceMeters, r.durationSeconds)} /km'),
          Text('Nasıl hissettirdi: ${r.feeling.label}'),
          const SizedBox(height: 16),
          Text('Notların', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final m in RunMood.values)
                ChoiceChip(
                  avatar: Icon(m.icon, size: 18),
                  label: Text(m.label),
                  selected: _mood == m,
                  onSelected: (_) => setState(() => _mood = m),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Bugünkü koşun nasıldı? Neler hissettin?',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              await ref
                  .read(historyProvider.notifier)
                  .updateNote(r.id, note: _note.text.trim(), mood: _mood);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Not kaydedildi')));
              }
            },
            child: const Text('Notu kaydet'),
          ),
        ],
      ),
    );
  }
}
