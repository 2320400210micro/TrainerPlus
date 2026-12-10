import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../history/history_controller.dart';
import '../history/run_labels.dart';
import '../history/run_record.dart';
import '../profile/profile.dart';
import '../score/run_score.dart';
import '../score/score_service.dart';
import '../social/social_service.dart';
import 'run_controller.dart';
import 'run_math.dart';

/// Koşu bittikten sonra hissi, ruh halini ve notu alıp kaydeder.
class PostRunCard extends ConsumerStatefulWidget {
  const PostRunCard({super.key, required this.run});

  final RunState run;

  @override
  ConsumerState<PostRunCard> createState() => _PostRunCardState();
}

class _PostRunCardState extends ConsumerState<PostRunCard> {
  EffortFeeling _feeling = EffortFeeling.comfortable;
  RunMood _mood = RunMood.good;
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final run = widget.run;
    final controller = ref.read(runControllerProvider.notifier);
    final history = await ref.read(historyProvider.future);
    final profile = ref.read(profileProvider).valueOrNull;
    final now = DateTime.now();
    final startedAt = run.startedAt ?? now.subtract(Duration(seconds: run.elapsedSeconds));

    final result = scoreRun(
      durationSeconds: run.elapsedSeconds,
      plannedMinutes: run.workout?.totalMinutes,
      feeling: _feeling,
      history: history,
      plannedRunsPerWeek: profile?.daysPerWeek ?? 3,
      now: now,
    );

    final record = RunRecord(
      id: startedAt.microsecondsSinceEpoch.toString(),
      startedAt: startedAt,
      durationSeconds: run.elapsedSeconds,
      distanceMeters: run.distanceMeters,
      plannedMinutes: run.workout?.totalMinutes,
      week: run.workout?.week,
      day: run.workout?.day,
      feeling: _feeling,
      mood: _mood,
      score: result.total,
      note: _note.text.trim(),
    );
    await ref.read(historyProvider.notifier).add(record);

    // Challenge ilerlemesini arka planda güncelle (çevrimdışıysa sonra senkronlanır).
    final social = ref.read(socialServiceProvider);
    if (social != null) {
      final all = await ref.read(historyProvider.future);
      social.syncAllProgress(all).catchError((Object _) {});
    }

    // Puan penceresi kapanınca koşu durumu sıfırlanır; ekran bunu görünce kapanır.
    if (!mounted) {
      controller.reset();
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Puanın: ${result.total}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(RunScore.label(result.total)),
            const SizedBox(height: 12),
            Text('Plana uyum: ${result.completion.round()} / 40'),
            Text('Düzenlilik: ${result.consistency.round()} / 30'),
            Text('Efor hissi: ${result.effort.round()} / 20'),
            Text('İlerleme: ${result.progress.round()} / 10'),
          ],
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam')),
        ],
      ),
    );
    controller.reset();
  }

  @override
  Widget build(BuildContext context) {
    final run = widget.run;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Koşu tamamlandı', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${formatDuration(run.elapsedSeconds)} · '
              '${(run.distanceMeters / 1000).toStringAsFixed(2)} km',
            ),
            const SizedBox(height: 16),
            Text('Nasıl hissettirdi?', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final f in EffortFeeling.values)
                  ChoiceChip(
                    label: Text(f.label),
                    selected: _feeling == f,
                    onSelected: (_) => setState(() => _feeling = f),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Ruh halin', style: textTheme.titleMedium),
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
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Koşucu notu (isteğe bağlı)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () => ref.read(runControllerProvider.notifier).reset(),
                    child: const Text('Kaydetme'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Kaydet'),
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
