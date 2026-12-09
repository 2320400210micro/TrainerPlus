import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routine_models.dart';
import 'routine_session_screen.dart';

final routinesProvider = FutureProvider<List<Routine>>(
  (ref) => const RoutineRepository().load(),
);

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Isınma ve esneme')),
      body: routines.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Programlar yüklenemedi: $e')),
        data: (list) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final r in list)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.self_improvement),
                  title: Text(r.title),
                  subtitle: Text(
                    '${r.exercises.length} hareket · yaklaşık ${r.totalMinutes} dk\n${r.when}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => RoutineDetailScreen(routine: r)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class RoutineDetailScreen extends StatelessWidget {
  const RoutineDetailScreen({super.key, required this.routine});

  final Routine routine;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(routine.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(routine.description, style: textTheme.bodyLarge),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Rehberli başlat'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RoutineSessionScreen(routine: routine),
              ),
            ),
          ),
          if (routine.note != null) ...[
            const SizedBox(height: 12),
            Text(routine.note!, style: textTheme.bodySmall),
          ],
          const SizedBox(height: 16),
          for (var i = 0; i < routine.exercises.length; i++)
            ExerciseCard(index: i + 1, exercise: routine.exercises[i]),
        ],
      ),
    );
  }
}

class ExerciseCard extends StatelessWidget {
  const ExerciseCard({super.key, required this.index, required this.exercise});

  final int index;
  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final e = exercise;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExerciseMedia(exercise: e, height: 140),
            const SizedBox(height: 12),
            Text('$index. ${e.name}', style: textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              '${e.durationSeconds} sn${e.perSide ? ' (her iki taraf)' : ''} · ${e.targets}',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(e.instruction),
            for (final tip in e.tips)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline, size: 16),
                    const SizedBox(width: 6),
                    Expanded(child: Text(tip, style: textTheme.bodySmall)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Hareketin görseli; görsel dosyası yoksa yer tutucu gösterir.
class ExerciseMedia extends StatelessWidget {
  const ExerciseMedia({super.key, required this.exercise, required this.height});

  final Exercise exercise;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.accessibility_new, size: 48, color: scheme.onSurfaceVariant),
          const SizedBox(height: 4),
          Text(
            'Görsel anlatım yakında',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
    final image = exercise.image;
    if (image == null) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        image,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }
}
