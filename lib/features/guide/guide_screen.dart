import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../routines/routines_screen.dart';
import 'guide_models.dart';

final guideSectionsProvider = FutureProvider<List<GuideSection>>(
  (ref) => const GuideRepository().load(),
);

const _icons = <String, IconData>{
  'directions_run': Icons.directions_run,
  'straighten': Icons.straighten,
  'flag': Icons.flag,
  'checkroom': Icons.checkroom,
  'restaurant': Icons.restaurant,
  'self_improvement': Icons.self_improvement,
  'menu_book': Icons.menu_book,
};

class GuideScreen extends ConsumerWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(guideSectionsProvider);
    return sections.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('İçerik yüklenemedi: $e')),
      data: (list) => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length + 2,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('Rehber', style: Theme.of(context).textTheme.headlineMedium),
            );
          }
          if (i == 1) {
            return Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: const Text('Isınma ve esneme programları'),
                subtitle: const Text('Süreli, sesli yönlendirmeli adım adım programlar'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RoutinesScreen()),
                ),
              ),
            );
          }
          final s = list[i - 2];
          return Card(
            child: ListTile(
              leading: Icon(_icons[s.icon] ?? Icons.menu_book),
              title: Text(s.title),
              subtitle: Text(s.summary),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => GuideDetailScreen(section: s)),
              ),
            ),
          );
        },
      ),
    );
  }
}

class GuideDetailScreen extends StatelessWidget {
  const GuideDetailScreen({super.key, required this.section});

  final GuideSection section;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(section.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(section.summary, style: textTheme.bodyLarge),
          const SizedBox(height: 16),
          for (final item in section.items) _ItemCard(item: item),
          for (final g in section.groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Text(g.name, style: textTheme.titleLarge),
            ),
            for (final item in g.items) _ItemCard(item: item),
          ],
          if (section.mediaNote != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(section.mediaNote!, style: textTheme.bodySmall),
            ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});

  final GuideItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(item.body),
          ],
        ),
      ),
    );
  }
}
