import '../profile/profile.dart';

/// Bir antrenmanın tek bir parçası (koşu veya yürüyüş).
class Segment {
  const Segment({required this.minutes, required this.isRun});

  final int minutes;
  final bool isRun;
}

class Workout {
  const Workout({required this.week, required this.day, required this.segments});

  /// 1'den başlar.
  final int week;

  /// Haftanın kaçıncı antrenmanı (1'den başlar).
  final int day;
  final List<Segment> segments;

  int get totalMinutes => segments.fold(0, (s, e) => s + e.minutes);
  int get runMinutes => segments.where((e) => e.isRun).fold(0, (s, e) => s + e.minutes);

  /// Kısa açıklama, örn. "5 dk ısınma yürüyüşü, 4 x (5 dk koşu + 2 dk yürüyüş), 5 dk soğuma".
  String get description {
    final main = segments.sublist(1, segments.length - 1);
    final buffer = StringBuffer('${segments.first.minutes} dk ısınma yürüyüşü, ');
    if (main.length == 1) {
      buffer.write('${main.first.minutes} dk kesintisiz koşu');
    } else {
      final run = main[0].minutes;
      final walk = main[1].minutes;
      buffer.write('${main.length ~/ 2} x ($run dk koşu + $walk dk yürüyüş)');
    }
    buffer.write(', ${segments.last.minutes} dk soğuma yürüyüşü');
    return buffer.toString();
  }
}

class _WeekSpec {
  const _WeekSpec(this.run, this.walk, this.reps);
  final int run;
  final int walk;
  final int reps;
}

/// 8 haftalık "sıfırdan 5 km'ye" yürü-koş planı üretir.
class PlanGenerator {
  static const _warmupMinutes = 5;
  static const _cooldownMinutes = 5;

  // Kademeli artan koş/yürü blokları. Son hafta kesintisiz koşu.
  static const _weeks = <_WeekSpec>[
    _WeekSpec(1, 2, 8),
    _WeekSpec(2, 2, 6),
    _WeekSpec(3, 2, 5),
    _WeekSpec(5, 2, 4),
    _WeekSpec(8, 2, 3),
    _WeekSpec(10, 1, 3),
    _WeekSpec(15, 1, 2),
  ];
  static const _finalWeekRunMinutes = 25;

  /// Seviyeye göre başlangıç haftası: biraz deneyimli olanlar 2. haftadan başlar.
  static int startWeek(Profile p) => p.level == RunnerLevel.someExperience ? 2 : 1;

  static List<Workout> generate(Profile profile) {
    final days = profile.daysPerWeek.clamp(2, 5);
    final first = startWeek(profile);
    final workouts = <Workout>[];
    var planWeek = 1;
    for (var w = first; w <= _weeks.length + 1; w++) {
      for (var d = 1; d <= days; d++) {
        workouts.add(Workout(week: planWeek, day: d, segments: _segments(w)));
      }
      planWeek++;
    }
    return workouts;
  }

  static List<Segment> _segments(int week) {
    final segs = <Segment>[const Segment(minutes: _warmupMinutes, isRun: false)];
    if (week > _weeks.length) {
      segs.add(const Segment(minutes: _finalWeekRunMinutes, isRun: true));
    } else {
      final spec = _weeks[week - 1];
      for (var i = 0; i < spec.reps; i++) {
        segs.add(Segment(minutes: spec.run, isRun: true));
        segs.add(Segment(minutes: spec.walk, isRun: false));
      }
    }
    segs.add(const Segment(minutes: _cooldownMinutes, isRun: false));
    return segs;
  }
}
