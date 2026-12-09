import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../history/history_controller.dart';
import '../profile/profile.dart';
import 'plan_generator.dart';

final planProvider = Provider<AsyncValue<List<Workout>>>((ref) {
  return ref.watch(profileProvider).whenData(PlanGenerator.generate);
});

class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planProvider);
    final done = ref.watch(completedWorkoutsProvider);
    return plan.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Plan oluşturulamadı: $e')),
      data: (workouts) {
        final weeks = <int, List<Workout>>{};
        for (final w in workouts) {
          weeks.putIfAbsent(w.week, () => []).add(w);
        }
        final textTheme = Theme.of(context).textTheme;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Plan', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              '${weeks.length} haftalık yürü-koş planın. Seviyeni veya haftalık '
              'gün sayını Profil sekmesinden değiştirebilirsin.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            for (final entry in weeks.entries)
              Card(
                child: ExpansionTile(
                  initiallyExpanded: entry.key == 1,
                  title: Text('${entry.key}. hafta'),
                  subtitle: Text('${entry.value.length} antrenman'),
                  children: [
                    for (final w in entry.value)
                      ListTile(
                        leading: done.contains('${w.week}-${w.day}')
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : const Icon(Icons.radio_button_unchecked),
                        title: Text('${w.day}. antrenman · ${w.totalMinutes} dk'),
                        subtitle: Text(w.description),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Ağrı veya aşırı yorgunluk hissedersen bir hafta geri dön ya da dinlen.',
              style: textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}
