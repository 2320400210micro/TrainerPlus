import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.durationSeconds,
    required this.perSide,
    required this.targets,
    required this.instruction,
    required this.tips,
    this.image,
    this.videoUrl,
  });

  final String id;
  final String name;

  /// Toplam süre; [perSide] ise yarısı bir taraf, yarısı diğer taraf içindir.
  final int durationSeconds;
  final bool perSide;
  final String targets;
  final String instruction;
  final List<String> tips;

  /// İsteğe bağlı görsel (asset yolu). Boşsa yer tutucu ikon gösterilir.
  final String? image;

  /// İsteğe bağlı video bağlantısı.
  final String? videoUrl;

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'] as String,
        name: json['name'] as String,
        durationSeconds: (json['durationSeconds'] as num).toInt(),
        perSide: json['perSide'] as bool? ?? false,
        targets: json['targets'] as String? ?? '',
        instruction: json['instruction'] as String? ?? '',
        tips: ((json['tips'] as List?) ?? const []).map((e) => e as String).toList(),
        image: json['image'] as String?,
        videoUrl: json['videoUrl'] as String?,
      );
}

class Routine {
  const Routine({
    required this.id,
    required this.title,
    required this.when,
    required this.description,
    required this.exercises,
    this.note,
  });

  final String id;
  final String title;
  final String when;
  final String description;
  final List<Exercise> exercises;
  final String? note;

  int get totalSeconds => exercises.fold(0, (s, e) => s + e.durationSeconds);

  /// Yukarı yuvarlanmış dakika.
  int get totalMinutes => (totalSeconds / 60).ceil();

  factory Routine.fromJson(Map<String, dynamic> json) => Routine(
        id: json['id'] as String,
        title: json['title'] as String,
        when: json['when'] as String? ?? '',
        description: json['description'] as String? ?? '',
        exercises: (json['exercises'] as List)
            .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
            .toList(),
        note: json['note'] as String?,
      );
}

class RoutineRepository {
  const RoutineRepository();

  Future<List<Routine>> load() async {
    final raw = await rootBundle.loadString('assets/content/routines.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return (data['routines'] as List)
        .map((r) => Routine.fromJson(r as Map<String, dynamic>))
        .toList();
  }
}
