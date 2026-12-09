import 'package:flutter_test/flutter_test.dart';
import 'package:trainerplus/features/history/run_record.dart';
import 'package:trainerplus/features/score/run_score.dart';
import 'package:trainerplus/features/stats/stats_math.dart';

RunRecord _run(DateTime at, {int seconds = 1800, double meters = 3000, int score = 70}) =>
    RunRecord(
      id: at.microsecondsSinceEpoch.toString(),
      startedAt: at,
      durationSeconds: seconds,
      distanceMeters: meters,
      feeling: EffortFeeling.comfortable,
      mood: RunMood.good,
      score: score,
    );

void main() {
  // 9 Aralık 2026 Çarşamba.
  final now = DateTime(2026, 12, 9, 10);

  group('buildBuckets', () {
    test('hafta: 7 sütun, pazartesiden başlar', () {
      final b = buildBuckets(const [], StatsPeriod.week, now);
      expect(b.length, 7);
      expect(b.first.label, 'Pzt');
      expect(b.first.start, DateTime(2026, 12, 7));
      expect(b.last.label, 'Paz');
      expect(b.last.start, DateTime(2026, 12, 13));
    });

    test('ay: Aralık 31 sütun', () {
      expect(buildBuckets(const [], StatsPeriod.month, now).length, 31);
    });

    test('ay: Şubat artık yıl olmayan yılda 28 sütun', () {
      expect(buildBuckets(const [], StatsPeriod.month, DateTime(2026, 2, 10)).length, 28);
    });

    test('yıl: 12 sütun', () {
      final b = buildBuckets(const [], StatsPeriod.year, now);
      expect(b.length, 12);
      expect(b.first.label, 'Oca');
      expect(b.last.label, 'Ara');
    });

    test('koşular doğru sütuna toplanır', () {
      final records = [
        _run(DateTime(2026, 12, 7, 7), seconds: 1200, meters: 2000),
        _run(DateTime(2026, 12, 7, 18), seconds: 600, meters: 1000),
        _run(DateTime(2026, 12, 9, 8), seconds: 1800, meters: 3500),
        _run(DateTime(2026, 11, 30, 8)), // bu hafta dışında
      ];
      final b = buildBuckets(records, StatsPeriod.week, now);
      expect(b[0].runs, 2);
      expect(b[0].seconds, 1800);
      expect(b[0].distanceKm, closeTo(3.0, 0.001));
      expect(b[2].runs, 1);
      final totals = totalsOf(b);
      expect(totals.runs, 3);
      expect(totals.distanceKm, closeTo(6.5, 0.001));
    });

    test('yıl görünümünde aynı aydaki koşular birleşir', () {
      final records = [
        _run(DateTime(2026, 12, 1)),
        _run(DateTime(2026, 12, 20)),
        _run(DateTime(2026, 3, 5)),
      ];
      final b = buildBuckets(records, StatsPeriod.year, now);
      expect(b[11].runs, 2);
      expect(b[2].runs, 1);
    });
  });

  group('currentStreak', () {
    test('bugün koşulduysa bugünden geriye sayar', () {
      final records = [
        _run(DateTime(2026, 12, 9, 7)),
        _run(DateTime(2026, 12, 8, 7)),
        _run(DateTime(2026, 12, 7, 7)),
        _run(DateTime(2026, 12, 5, 7)),
      ];
      expect(currentStreak(records, now), 3);
    });

    test('bugün koşulmadıysa dünden saymaya devam eder', () {
      final records = [
        _run(DateTime(2026, 12, 8, 7)),
        _run(DateTime(2026, 12, 7, 7)),
      ];
      expect(currentStreak(records, now), 2);
    });

    test('dün ve bugün koşulmadıysa seri 0', () {
      expect(currentStreak([_run(DateTime(2026, 12, 6))], now), 0);
    });
  });

  test('recentScores eskiden yeniye sıralar ve sınırlar', () {
    final records = [
      for (var i = 1; i <= 12; i++) _run(DateTime(2026, 12, i), score: i * 5),
    ];
    final s = recentScores(records, count: 10);
    expect(s.length, 10);
    expect(s.first, 15);
    expect(s.last, 60);
  });
}
