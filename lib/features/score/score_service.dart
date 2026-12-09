import '../history/run_record.dart';
import 'run_score.dart';

/// Serbest koşularda "plana uyum" için kullanılan referans süre (dakika).
const double freeRunReferenceMinutes = 20;

/// Bitmiş bir koşunun puanını geçmiş kayıtlara göre hesaplar.
RunScoreResult scoreRun({
  required int durationSeconds,
  required int? plannedMinutes,
  required EffortFeeling feeling,
  required List<RunRecord> history,
  required int plannedRunsPerWeek,
  required DateTime now,
}) {
  final actualMinutes = durationSeconds / 60;
  final weekAgo = now.subtract(const Duration(days: 7));
  // Bu koşu da sayıldığı için +1.
  final runsLast7Days = history.where((r) => r.startedAt.isAfter(weekAgo)).length + 1;
  final previousLongest = history.isEmpty
      ? 0.0
      : history.map((r) => r.durationSeconds / 60).reduce((a, b) => a > b ? a : b);

  return RunScore.calculate(RunScoreInput(
    plannedMinutes: plannedMinutes?.toDouble() ?? freeRunReferenceMinutes,
    actualMinutes: actualMinutes,
    runsLast7Days: runsLast7Days,
    plannedRunsPerWeek: plannedRunsPerWeek,
    feeling: feeling,
    previousLongestMinutes: previousLongest,
  ));
}
