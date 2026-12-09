import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../run/run_controller.dart' show speakerProvider;
import '../run/run_math.dart';
import '../run/voice_coach.dart';
import 'routine_models.dart';
import 'routine_session.dart';
import 'routines_screen.dart' show ExerciseMedia;

/// Hareketleri sırayla, süre sayarak ve sesli yönlendirerek gösterir.
class RoutineSessionScreen extends ConsumerStatefulWidget {
  const RoutineSessionScreen({super.key, required this.routine});

  final Routine routine;

  @override
  ConsumerState<RoutineSessionScreen> createState() => _RoutineSessionScreenState();
}

class _RoutineSessionScreenState extends ConsumerState<RoutineSessionScreen> {
  late final RoutineSession _session;
  late final Speaker _speaker;
  Timer? _timer;
  bool _paused = false;
  bool _voice = true;

  @override
  void initState() {
    super.initState();
    _session = RoutineSession(widget.routine);
    _speaker = ref.read(speakerProvider);
    _say(_session.start());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _speaker.stop();
    super.dispose();
  }

  void _onTick() {
    if (_paused || _session.finished) return;
    final cues = _session.tick();
    setState(() {});
    _say(cues);
    if (_session.finished) _timer?.cancel();
  }

  void _say(List<String> cues) {
    if (_voice && cues.isNotEmpty) _speaker.speak(cues.join(' '));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final s = _session;
    final e = s.current;
    final total = widget.routine.exercises.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.routine.title),
        actions: [
          IconButton(
            tooltip: _voice ? 'Sesi kapat' : 'Sesi aç',
            icon: Icon(_voice ? Icons.volume_up : Icons.volume_off),
            onPressed: () {
              setState(() => _voice = !_voice);
              if (!_voice) _speaker.stop();
            },
          ),
        ],
      ),
      body: s.finished ? _done(context) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LinearProgressIndicator(value: (s.index) / total),
          const SizedBox(height: 4),
          Text('Hareket ${s.index + 1} / $total', style: textTheme.bodySmall),
          const SizedBox(height: 12),
          ExerciseMedia(exercise: e, height: 180),
          const SizedBox(height: 16),
          Text(e.name, style: textTheme.headlineSmall),
          if (s.side != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Taraf ${s.side} / 2', style: textTheme.titleMedium),
            ),
          const SizedBox(height: 8),
          Center(child: Text(formatDuration(s.secondsLeft), style: textTheme.displayLarge)),
          const SizedBox(height: 8),
          Text(e.instruction),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Önceki',
                icon: const Icon(Icons.skip_previous),
                onPressed: () {
                  setState(() {});
                  _say(s.previous());
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                  label: Text(_paused ? 'Devam' : 'Duraklat'),
                  onPressed: () => setState(() => _paused = !_paused),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.outlined(
                tooltip: 'Sonraki',
                icon: const Icon(Icons.skip_next),
                onPressed: () {
                  final cues = s.next();
                  setState(() {});
                  _say(cues);
                  if (s.finished) _timer?.cancel();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _done(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, size: 72, color: Colors.green),
            const SizedBox(height: 12),
            Text('Program tamamlandı', style: textTheme.headlineSmall),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kapat'),
            ),
          ],
        ),
      ),
    );
  }
}
