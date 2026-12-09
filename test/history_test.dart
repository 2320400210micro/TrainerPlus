import 'package:flutter_test/flutter_test.dart';
import 'package:trainerplus/features/history/run_record.dart';
import 'package:trainerplus/features/score/run_score.dart';
import 'package:trainerplus/features/score/score_service.dart';

RunRecord _record({
  required DateTime at,
  int seconds = 1800,
  int score = 70,
}) =>
    RunRecord(
      id: at.microsecondsSinceEpoch.toString(),
      startedAt: at,
      durationSeconds: seconds,
      distanceMeters: 3000,
      feeling: EffortFeeling.comfortable,
      mood: RunMood.good,
      score: score,
    );

void main() {
  test('RunRecord JSON gidiş-dönüş', () {
    final r = RunRecord(
      id: '1',
      startedAt: DateTime(2026, 12, 9, 8, 30),
      durationSeconds: 1500,
      distanceMeters: 2750.5,
      plannedMinutes: 25,
      week: 2,
      day: 1,
      feeling: EffortFeeling.challenging,
      mood: RunMood.great,
      score: 88,
      note: 'Güzel bir sabahtı',
    );
    final back = RunRecord.fromJson(r.toJson());
    expect(back.id, '1');
    expect(back.startedAt, r.startedAt);
    expect(back.durationSeconds, 1500);
    expect(back.distanceMeters, 2750.5);
    expect(back.week, 2);
    expect(back.isPlanned, isTrue);
    expect(back.feeling, EffortFeeling.challenging);
    expect(back.mood, RunMood.great);
    expect(back.note, 'Güzel bir sabahtı');
  });

  test('serbest koşu planlı sayılmaz', () {
    expect(_record(at: DateTime(2026, 12, 9)).isPlanned, isFalse);
  });

  test('copyWith yalnızca not ve ruh halini değiştirir', () {
    final r = _record(at: DateTime(2026, 12, 9)).copyWith(note: 'x', mood: RunMood.tired);
    expect(r.note, 'x');
    expect(r.mood, RunMood.tired);
    expect(r.score, 70);
  });

  test('ilk koşu: plana tam uyum ve rahat his yüksek puan verir', () {
    final res = scoreRun(
      durationSeconds: 25 * 60,
      plannedMinutes: 25,
      feeling: EffortFeeling.comfortable,
      history: const [],
      plannedRunsPerWeek: 3,
      now: DateTime(2026, 12, 9),
    );
    // Tamamlama 40 + efor 20 + ilerleme 10 + düzenlilik 10 (1/3 koşu).
    expect(res.total, 80);
  });

  test('son 7 gündeki koşular düzenlilik puanına eklenir', () {
    final now = DateTime(2026, 12, 9, 12);
    final res = scoreRun(
      durationSeconds: 20 * 60,
      plannedMinutes: 20,
      feeling: EffortFeeling.comfortable,
      history: [
        _record(at: now.subtract(const Duration(days: 2)), seconds: 20 * 60),
        _record(at: now.subtract(const Duration(days: 4)), seconds: 20 * 60),
        _record(at: now.subtract(const Duration(days: 20)), seconds: 20 * 60),
      ],
      plannedRunsPerWeek: 3,
      now: now,
    );
    // 2 eski + bu koşu = 3 koşu → düzenlilik tam (30).
    expect(res.consistency, closeTo(30, 0.001));
  });
}
