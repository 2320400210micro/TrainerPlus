import '../score/run_score.dart';

enum RunMood { great, good, okay, tired }

/// Kaydedilmiş bir koşu.
class RunRecord {
  const RunRecord({
    required this.id,
    required this.startedAt,
    required this.durationSeconds,
    required this.distanceMeters,
    required this.feeling,
    required this.mood,
    required this.score,
    this.plannedMinutes,
    this.week,
    this.day,
    this.note = '',
  });

  final String id;
  final DateTime startedAt;
  final int durationSeconds;
  final double distanceMeters;

  /// Planlı antrenmanın toplam süresi; serbest koşuda null.
  final int? plannedMinutes;

  /// Planlı antrenmanın hafta/gün bilgisi; serbest koşuda null.
  final int? week;
  final int? day;

  final EffortFeeling feeling;
  final RunMood mood;
  final int score;
  final String note;

  bool get isPlanned => week != null && day != null;

  RunRecord copyWith({String? note, RunMood? mood}) => RunRecord(
        id: id,
        startedAt: startedAt,
        durationSeconds: durationSeconds,
        distanceMeters: distanceMeters,
        feeling: feeling,
        mood: mood ?? this.mood,
        score: score,
        plannedMinutes: plannedMinutes,
        week: week,
        day: day,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'startedAt': startedAt.toIso8601String(),
        'durationSeconds': durationSeconds,
        'distanceMeters': distanceMeters,
        'plannedMinutes': plannedMinutes,
        'week': week,
        'day': day,
        'feeling': feeling.index,
        'mood': mood.index,
        'score': score,
        'note': note,
      };

  factory RunRecord.fromJson(Map<String, dynamic> json) => RunRecord(
        id: json['id'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String),
        durationSeconds: (json['durationSeconds'] as num).toInt(),
        distanceMeters: (json['distanceMeters'] as num).toDouble(),
        plannedMinutes: (json['plannedMinutes'] as num?)?.toInt(),
        week: (json['week'] as num?)?.toInt(),
        day: (json['day'] as num?)?.toInt(),
        feeling: _enumAt(EffortFeeling.values, json['feeling']),
        mood: _enumAt(RunMood.values, json['mood']),
        score: (json['score'] as num).toInt(),
        note: json['note'] as String? ?? '',
      );
}

T _enumAt<T>(List<T> values, dynamic index) {
  final i = (index as num?)?.toInt() ?? 0;
  return values[i.clamp(0, values.length - 1)];
}
