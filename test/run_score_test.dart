import 'package:flutter_test/flutter_test.dart';
import 'package:trainerplus/features/score/run_score.dart';

void main() {
  test('plana tam uyan, rahat koşu yüksek puan alır', () {
    final r = RunScore.calculate(const RunScoreInput(
      plannedMinutes: 30,
      actualMinutes: 33,
      runsLast7Days: 3,
      plannedRunsPerWeek: 3,
      feeling: EffortFeeling.comfortable,
      previousLongestMinutes: 30,
    ));
    expect(r.total, 100);
  });

  test('hiç koşmamak düşük puan verir', () {
    final r = RunScore.calculate(const RunScoreInput(
      plannedMinutes: 30,
      actualMinutes: 0,
      runsLast7Days: 0,
      plannedRunsPerWeek: 3,
      feeling: EffortFeeling.tooHard,
      previousLongestMinutes: 30,
    ));
    expect(r.total, lessThan(20));
  });

  test('puan her zaman 0-100 arasındadır', () {
    final r = RunScore.calculate(const RunScoreInput(
      plannedMinutes: 10,
      actualMinutes: 100,
      runsLast7Days: 20,
      plannedRunsPerWeek: 2,
      feeling: EffortFeeling.challenging,
      previousLongestMinutes: 5,
    ));
    expect(r.total, inInclusiveRange(0, 100));
  });
}
