import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trainerplus/features/routines/routine_models.dart';
import 'package:trainerplus/features/routines/routine_session.dart';

Routine _routine() => const Routine(
      id: 't',
      title: 'Test',
      when: '',
      description: '',
      exercises: [
        Exercise(
          id: 'a',
          name: 'Bir',
          durationSeconds: 4,
          perSide: true,
          targets: '',
          instruction: '',
          tips: [],
        ),
        Exercise(
          id: 'b',
          name: 'İki',
          durationSeconds: 2,
          perSide: false,
          targets: '',
          instruction: '',
          tips: [],
        ),
      ],
    );

void main() {
  test('başlangıçta ilk hareket tanıtılır', () {
    final s = RoutineSession(_routine());
    expect(s.start().single, contains('Bir'));
    expect(s.start().single, contains('Her iki taraf'));
  });

  test('iki taraflı harekette yarı sürede taraf değişir', () {
    final s = RoutineSession(_routine());
    expect(s.side, 1);
    expect(s.tick(), isEmpty); // 3 sn kaldı
    expect(s.tick().single, 'Tarafı değiştir.'); // 2 sn kaldı
    expect(s.side, 2);
  });

  test('süre bitince sonraki harekete geçilir', () {
    final s = RoutineSession(_routine());
    for (var i = 0; i < 3; i++) {
      s.tick();
    }
    final cues = s.tick();
    expect(s.index, 1);
    expect(cues.single, contains('İki'));
    expect(s.secondsLeft, 2);
  });

  test('son hareket bitince program tamamlanır', () {
    final s = RoutineSession(_routine());
    List<String> last = const [];
    for (var i = 0; i < 6; i++) {
      last = s.tick();
    }
    expect(s.finished, isTrue);
    expect(last.single, contains('tamamlandı'));
    expect(s.tick(), isEmpty);
  });

  test('önceki hareket süreyi sıfırlar', () {
    final s = RoutineSession(_routine());
    for (var i = 0; i < 4; i++) {
      s.tick();
    }
    s.tick();
    expect(s.index, 1);
    s.previous();
    expect(s.index, 0);
    expect(s.secondsLeft, 4);
  });

  test('routines.json geçerli ve süreler tutarlı', () {
    final data = jsonDecode(File('assets/content/routines.json').readAsStringSync())
        as Map<String, dynamic>;
    final routines = (data['routines'] as List)
        .map((r) => Routine.fromJson(r as Map<String, dynamic>))
        .toList();
    expect(routines.map((r) => r.id), ['warmup', 'cooldown', 'stretching']);
    expect(routines.first.totalSeconds, 350);
    for (final r in routines) {
      expect(r.exercises, isNotEmpty);
      for (final e in r.exercises) {
        expect(e.durationSeconds, greaterThan(0));
        // İki taraflı hareketlerin süresi çift olmalı.
        if (e.perSide) expect(e.durationSeconds.isEven, isTrue);
      }
    }
  });
}
