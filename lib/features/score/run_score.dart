/// TrainerPlus basit puanlama sistemi.
///
/// Nabız, VO2 gibi karmaşık değerler yerine 0-100 arası tek bir puan üretir.
/// Dört bileşenden oluşur:
///  - Tamamlama (40 puan): planlanan süreye ne kadar ulaşıldı
///  - Düzenlilik (30 puan): son 7 günde planlanan koşu sayısına ulaşma
///  - Efor hissi (20 puan): kişinin "nasıl hissettirdi" cevabı
///  - İlerleme (10 puan): önceki en uzun koşuya göre gelişim
enum EffortFeeling {
  tooEasy, // Çok kolaydı
  comfortable, // Rahattı (ideal)
  challenging, // Zorlayıcıydı (ideal)
  tooHard, // Çok zordu
}

class RunScoreInput {
  const RunScoreInput({
    required this.plannedMinutes,
    required this.actualMinutes,
    required this.runsLast7Days,
    required this.plannedRunsPerWeek,
    required this.feeling,
    required this.previousLongestMinutes,
  });

  final double plannedMinutes;
  final double actualMinutes;
  final int runsLast7Days;
  final int plannedRunsPerWeek;
  final EffortFeeling feeling;
  final double previousLongestMinutes;
}

class RunScoreResult {
  const RunScoreResult({
    required this.total,
    required this.completion,
    required this.consistency,
    required this.effort,
    required this.progress,
  });

  final int total;
  final double completion;
  final double consistency;
  final double effort;
  final double progress;
}

class RunScore {
  static const double _completionMax = 40;
  static const double _consistencyMax = 30;
  static const double _effortMax = 20;
  static const double _progressMax = 10;

  static RunScoreResult calculate(RunScoreInput input) {
    final completion = _completionMax * _ratio(input.actualMinutes, input.plannedMinutes);
    final consistency = _consistencyMax *
        _ratio(input.runsLast7Days.toDouble(), input.plannedRunsPerWeek.toDouble());
    final effort = _effortMax * _effortFactor(input.feeling);
    final progress = _progressMax * _progressFactor(input);

    final total = (completion + consistency + effort + progress).round().clamp(0, 100);
    return RunScoreResult(
      total: total,
      completion: completion,
      consistency: consistency,
      effort: effort,
      progress: progress,
    );
  }

  /// 0..1 arası oran; hedefi aşmak puanı artırmaz.
  static double _ratio(double actual, double target) {
    if (target <= 0) return 1;
    return (actual / target).clamp(0.0, 1.0);
  }

  static double _effortFactor(EffortFeeling feeling) {
    switch (feeling) {
      case EffortFeeling.comfortable:
      case EffortFeeling.challenging:
        return 1.0;
      case EffortFeeling.tooEasy:
        return 0.7;
      case EffortFeeling.tooHard:
        return 0.5;
    }
  }

  /// Önceki en uzun süreyi aşma: eşitse 0.5, %10 ve üzeri artışta 1.0.
  static double _progressFactor(RunScoreInput input) {
    if (input.previousLongestMinutes <= 0) return 1;
    final change = input.actualMinutes / input.previousLongestMinutes;
    if (change >= 1.1) return 1;
    if (change >= 1.0) return 0.5 + (change - 1.0) * 5; // 1.0 -> 0.5, 1.1 -> 1.0
    return (change * 0.5).clamp(0.0, 0.5);
  }

  /// Puanı yeni başlayanlar için anlaşılır bir etikete çevirir.
  static String label(int score) {
    if (score >= 85) return 'Harika';
    if (score >= 70) return 'Çok iyi';
    if (score >= 50) return 'İyi gidiyorsun';
    if (score >= 30) return 'Devam et';
    return 'Küçük adımlar da sayılır';
  }
}
