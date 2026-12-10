import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../history/history_controller.dart';
import 'social_models.dart';
import 'social_service.dart';

class CreateChallengeScreen extends ConsumerStatefulWidget {
  const CreateChallengeScreen({super.key});

  @override
  ConsumerState<CreateChallengeScreen> createState() => _CreateChallengeScreenState();
}

class _CreateChallengeScreenState extends ConsumerState<CreateChallengeScreen> {
  final _title = TextEditingController();
  final _target = TextEditingController(text: '20');
  ChallengeType _type = ChallengeType.distance;
  late DateTimeRange _range;
  final _selected = <String>{};
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    _range = DateTimeRange(start: start, end: DateTime(start.year, start.month, start.day + 6));
  }

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  Future<void> _create(List<Friend> friends) async {
    final service = ref.read(socialServiceProvider);
    if (service == null || _busy) return;

    final target = double.tryParse(_target.text.trim().replaceAll(',', '.'));
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Challenge için bir ad gir.');
      return;
    }
    if (target == null || target <= 0) {
      setState(() => _error = 'Geçerli bir hedef gir.');
      return;
    }
    if (_selected.isEmpty) {
      setState(() => _error = 'En az bir arkadaş seç.');
      return;
    }
    if (_selected.length > 9) {
      setState(() => _error = 'En fazla 9 arkadaş davet edebilirsin.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final invited = friends.where((f) => _selected.contains(f.uid)).toList();
      final challenge = await service.createChallenge(
        title: _title.text,
        type: _type,
        target: target,
        start: _range.start,
        end: _range.end,
        invited: invited,
      );
      // İlk ilerlemeni hemen yaz (en iyi çaba).
      try {
        final records = await ref.read(historyProvider.future);
        await service.syncProgress(challenge, records);
      } catch (_) {}
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = 'Challenge oluşturulamadı: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final friends = ref.watch(friendsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni challenge')),
      body: friends.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Arkadaşlar yüklenemedi: $e')),
        data: (list) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _title,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'Challenge adı'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ChallengeType>(
              isExpanded: true,
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Ölçüt'),
              items: [
                for (final t in ChallengeType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (v) => setState(() => _type = v ?? _type),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _target,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Hedef (${_type.unit})'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.date_range),
              label: Text('${formatDay(_range.start)} - ${formatDay(_range.end)}'),
              onPressed: _pickRange,
            ),
            const SizedBox(height: 16),
            Text('Arkadaşlarını davet et', style: Theme.of(context).textTheme.titleMedium),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Önce Arkadaşlar sekmesinden arkadaş eklemelisin.'),
              ),
            for (final f in list)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(f.displayName),
                value: _selected.contains(f.uid),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _selected.add(f.uid);
                  } else {
                    _selected.remove(f.uid);
                  }
                }),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : () => _create(list),
              child: const Text('Challenge\'ı başlat'),
            ),
          ],
        ),
      ),
    );
  }
}

class ChallengeDetailScreen extends ConsumerStatefulWidget {
  const ChallengeDetailScreen({super.key, required this.challenge});

  final Challenge challenge;

  @override
  ConsumerState<ChallengeDetailScreen> createState() => _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState extends ConsumerState<ChallengeDetailScreen> {
  @override
  void initState() {
    super.initState();
    // Açılışta kendi ilerlemeni güncelle (en iyi çaba).
    Future.microtask(() async {
      try {
        final service = ref.read(socialServiceProvider);
        final records = await ref.read(historyProvider.future);
        await service?.syncProgress(widget.challenge, records);
      } catch (_) {}
    });
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Challenge silinsin mi?'),
        content: const Text('Bu challenge tüm katılımcılar için kaldırılır.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(socialServiceProvider)?.deleteChallenge(widget.challenge.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.challenge;
    final me = ref.watch(authStateProvider).valueOrNull?.uid;
    final progress = ref.watch(progressProvider(c.id)).valueOrNull ?? const <String, double>{};
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();

    final rows = [
      for (final uid in c.participantUids)
        (uid: uid, name: c.participantNames[uid] ?? 'Koşucu', value: progress[uid] ?? 0.0),
    ]..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: Text(c.title),
        actions: [
          if (c.creatorUid == me)
            IconButton(
              tooltip: 'Sil',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${c.type.label} · hedef ${c.type.format(c.target)}',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '${formatDay(c.start)} - ${formatDay(c.end)}'
            '${c.hasEnded(now) ? ' · Bitti' : (c.isActive(now) ? ' · Devam ediyor' : ' · Henüz başlamadı')}',
          ),
          const SizedBox(height: 16),
          Text('Sıralama', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          for (var i = 0; i < rows.length; i++)
            Card(
              color: rows[i].uid == me
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(radius: 14, child: Text('${i + 1}')),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            rows[i].uid == me ? '${rows[i].name} (sen)' : rows[i].name,
                            style: textTheme.titleSmall,
                          ),
                        ),
                        Text(c.type.format(rows[i].value)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: c.target <= 0 ? 0 : (rows[i].value / c.target).clamp(0.0, 1.0),
                    ),
                    if (c.target > 0 && rows[i].value >= c.target)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text('Hedefe ulaştı!'),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'İlerlemeler, her katılımcı uygulamayı açtığında veya bir koşu kaydettiğinde güncellenir.',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
