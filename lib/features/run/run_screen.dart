import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../plan/plan_generator.dart';
import '../routines/routines_screen.dart';
import '../plan/plan_screen.dart';
import 'post_run_card.dart';
import 'run_controller.dart';
import 'run_math.dart';

/// Koşu ekranı. Ana ekrandan tam ekran açılır.
///
/// [autoStart] doğruysa ekran açılır açılmaz [workout] ile (null ise serbest
/// koşu olarak) koşuyu başlatır. Koşu kaydedilince veya vazgeçilince ekran
/// kendiliğinden kapanır.
class RunScreen extends ConsumerStatefulWidget {
  const RunScreen({super.key, this.workout, this.autoStart = false});

  final Workout? workout;
  final bool autoStart;

  @override
  ConsumerState<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends ConsumerState<RunScreen> {
  /// -1: serbest koşu, aksi halde plandaki antrenmanın sırası.
  int _selectedWorkout = 0;
  late bool _voice;

  @override
  void initState() {
    super.initState();
    _voice = ref.read(runControllerProvider.notifier).voiceEnabled;
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final controller = ref.read(runControllerProvider.notifier);
        if (ref.read(runControllerProvider).status == RunStatus.idle) {
          controller.start(workout: widget.workout);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(runControllerProvider);
    final plan = ref.watch(planProvider).valueOrNull ?? const <Workout>[];
    final controller = ref.read(runControllerProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    // Kaydedildikten veya vazgeçildikten sonra (bitti → boş) ekranı kapat.
    ref.listen<RunState>(runControllerProvider, (previous, next) {
      if (previous?.status == RunStatus.finished && next.status == RunStatus.idle) {
        if (mounted) Navigator.of(context).maybePop();
      }
    });

    final starting = widget.autoStart && run.status == RunStatus.idle;

    return Scaffold(
      appBar: AppBar(title: const Text('Koşu')),
      body: SafeArea(
        child: starting
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (run.status == RunStatus.finished)
                    PostRunCard(run: run)
                  else ...[
                    if (run.status == RunStatus.idle) ..._setup(plan, run, controller),
                    if (run.status != RunStatus.idle) ..._stats(context, run),
                    const SizedBox(height: 16),
                    _buttons(run, controller, plan),
                  ],
                  if (run.message != null) ...[
                    const SizedBox(height: 12),
                    Text(run.message!, style: textTheme.bodySmall),
                  ],
                ],
              ),
      ),
    );
  }

  List<Widget> _setup(List<Workout> plan, RunState run, RunController controller) {
    return [
      DropdownButtonFormField<int>(
        isExpanded: true,
        initialValue: _selectedWorkout < plan.length ? _selectedWorkout : -1,
        decoration: const InputDecoration(labelText: 'Antrenman'),
        items: [
          const DropdownMenuItem<int>(value: -1, child: Text('Serbest koşu')),
          for (var i = 0; i < plan.length; i++)
            DropdownMenuItem<int>(
              value: i,
              child: Text('${plan[i].week}. hafta · ${plan[i].day}. antrenman'),
            ),
        ],
        onChanged: (v) => setState(() => _selectedWorkout = v ?? -1),
      ),
      OutlinedButton.icon(
        icon: const Icon(Icons.self_improvement),
        label: const Text('Isınma / esneme programları'),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RoutinesScreen()),
        ),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Sesli koç'),
        subtitle: const Text('Geçişleri ve hatırlatmaları sesli söyler'),
        value: _voice,
        onChanged: (v) {
          setState(() => _voice = v);
          controller.setVoiceEnabled(v);
        },
      ),
      if (_selectedWorkout >= 0 && _selectedWorkout < plan.length)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(plan[_selectedWorkout].description),
        ),
    ];
  }

  List<Widget> _stats(BuildContext context, RunState run) {
    final textTheme = Theme.of(context).textTheme;
    final seg = run.currentSegment;
    final segText = seg == null
        ? null
        : (seg.isRun ? 'Şimdi: KOŞ (${seg.minutes} dk)' : 'Şimdi: YÜRÜ (${seg.minutes} dk)');
    return [
      Center(
        child: Text(
          formatDuration(run.elapsedSeconds),
          style: textTheme.displayLarge,
        ),
      ),
      if (segText != null)
        Center(child: Text(segText, style: textTheme.titleLarge)),
      const SizedBox(height: 16),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _Stat(
            label: 'Mesafe',
            value: run.locationAvailable
                ? '${(run.distanceMeters / 1000).toStringAsFixed(2)} km'
                : '--',
          ),
          _Stat(
            label: 'Tempo',
            value: run.locationAvailable
                ? '${formatPace(run.distanceMeters, run.elapsedSeconds)} /km'
                : '--',
          ),
        ],
      ),
      if (run.lastCue != null) ...[
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.record_voice_over),
            title: Text(run.lastCue!),
          ),
        ),
      ],
    ];
  }

  Widget _buttons(RunState run, RunController controller, List<Workout> plan) {
    switch (run.status) {
      case RunStatus.idle:
      case RunStatus.finished:
        return FilledButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: const Text('Başlat'),
          onPressed: () {
            controller.setVoiceEnabled(_voice);
            final w = _selectedWorkout >= 0 && _selectedWorkout < plan.length
                ? plan[_selectedWorkout]
                : null;
            controller.start(workout: w);
          },
        );
      case RunStatus.running:
        return Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.pause),
              label: const Text('Duraklat'),
              onPressed: controller.pause,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.stop),
              label: const Text('Bitir'),
              onPressed: controller.finish,
            ),
          ),
        ]);
      case RunStatus.paused:
        return Row(children: [
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text('Devam'),
              onPressed: controller.resume,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.stop),
              label: const Text('Bitir'),
              onPressed: controller.finish,
            ),
          ),
        ]);
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(children: [
      Text(value, style: textTheme.headlineSmall),
      Text(label, style: textTheme.bodySmall),
    ]);
  }
}
