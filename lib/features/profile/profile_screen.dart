import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'profile.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  RunnerLevel _level = RunnerLevel.beginner;
  RunnerGoal _goal = RunnerGoal.fiveK;
  int _days = 3;
  bool _loaded = false;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  void _fill(Profile p) {
    if (_loaded) return;
    _loaded = true;
    _name.text = p.name;
    _age.text = p.age?.toString() ?? '';
    _height.text = p.heightCm?.toString() ?? '';
    _weight.text = p.weightKg?.toString() ?? '';
    _level = p.level;
    _goal = p.goal;
    _days = p.daysPerWeek;
  }

  double? _num(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    final profile = Profile(
      name: _name.text.trim(),
      age: int.tryParse(_age.text.trim()),
      heightCm: _num(_height.text),
      weightKg: _num(_weight.text),
      level: _level,
      goal: _goal,
      daysPerWeek: _days,
    );
    await ref.read(profileProvider.notifier).save(profile);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profil kaydedildi')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(profileProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Profil yüklenemedi: $e')),
      data: (p) {
        _fill(p);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Profil', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Adın'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _numField(_age, 'Yaş')),
              const SizedBox(width: 12),
              Expanded(child: _numField(_height, 'Boy (cm)')),
              const SizedBox(width: 12),
              Expanded(child: _numField(_weight, 'Kilo (kg)')),
            ]),
            const SizedBox(height: 16),
            DropdownButtonFormField<RunnerLevel>(
              isExpanded: true,
              initialValue: _level,
              decoration: const InputDecoration(labelText: 'Seviyen'),
              items: [
                for (final l in RunnerLevel.values)
                  DropdownMenuItem(value: l, child: Text(l.label)),
              ],
              onChanged: (v) => setState(() => _level = v ?? _level),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<RunnerGoal>(
              isExpanded: true,
              initialValue: _goal,
              decoration: const InputDecoration(labelText: 'Hedefin'),
              items: [
                for (final g in RunnerGoal.values)
                  DropdownMenuItem(value: g, child: Text(g.label)),
              ],
              onChanged: (v) => setState(() => _goal = v ?? _goal),
            ),
            const SizedBox(height: 12),
            Text('Haftada kaç gün koşabilirsin? ($_days)'),
            Slider(
              value: _days.toDouble(),
              min: 2,
              max: 5,
              divisions: 3,
              label: '$_days gün',
              onChanged: (v) => setState(() => _days = v.round()),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: const Text('Kaydet')),
            const SizedBox(height: 16),
            Text(
              'Bilgilerin yalnızca cihazında saklanır. Sağlık sorunun varsa '
              'veya uzun süredir hareketsizsen, başlamadan önce doktoruna danış.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }

  Widget _numField(TextEditingController c, String label) => TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
      );
}
