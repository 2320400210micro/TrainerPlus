import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum RunnerLevel { beginner, someExperience }

enum RunnerGoal { healthy, fiveK, tenK }

extension RunnerLevelText on RunnerLevel {
  String get label => switch (this) {
        RunnerLevel.beginner => 'Hiç koşmadım / yeni başlıyorum',
        RunnerLevel.someExperience => 'Biraz koştum, ara verdim',
      };
}

extension RunnerGoalText on RunnerGoal {
  String get label => switch (this) {
        RunnerGoal.healthy => 'Sağlıklı kalmak',
        RunnerGoal.fiveK => '5 km koşmak',
        RunnerGoal.tenK => '10 km koşmak',
      };
}

class Profile {
  const Profile({
    this.name = '',
    this.age,
    this.heightCm,
    this.weightKg,
    this.level = RunnerLevel.beginner,
    this.goal = RunnerGoal.fiveK,
    this.daysPerWeek = 3,
  });

  final String name;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final RunnerLevel level;
  final RunnerGoal goal;
  final int daysPerWeek;

  Profile copyWith({
    String? name,
    int? age,
    double? heightCm,
    double? weightKg,
    RunnerLevel? level,
    RunnerGoal? goal,
    int? daysPerWeek,
  }) =>
      Profile(
        name: name ?? this.name,
        age: age ?? this.age,
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
        level: level ?? this.level,
        goal: goal ?? this.goal,
        daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      );
}

class ProfileController extends AsyncNotifier<Profile> {
  static const _k = 'profile.';

  @override
  Future<Profile> build() async {
    final p = await SharedPreferences.getInstance();
    return Profile(
      name: p.getString('${_k}name') ?? '',
      age: p.getInt('${_k}age'),
      heightCm: p.getDouble('${_k}height'),
      weightKg: p.getDouble('${_k}weight'),
      level: RunnerLevel.values[(p.getInt('${_k}level') ?? 0).clamp(0, RunnerLevel.values.length - 1)],
      goal: RunnerGoal.values[(p.getInt('${_k}goal') ?? 1).clamp(0, RunnerGoal.values.length - 1)],
      daysPerWeek: (p.getInt('${_k}days') ?? 3).clamp(2, 5),
    );
  }

  Future<void> save(Profile profile) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('${_k}name', profile.name);
    if (profile.age != null) await p.setInt('${_k}age', profile.age!);
    if (profile.heightCm != null) await p.setDouble('${_k}height', profile.heightCm!);
    if (profile.weightKg != null) await p.setDouble('${_k}weight', profile.weightKg!);
    await p.setInt('${_k}level', profile.level.index);
    await p.setInt('${_k}goal', profile.goal.index);
    await p.setInt('${_k}days', profile.daysPerWeek);
    state = AsyncData(profile);
  }
}

final profileProvider =
    AsyncNotifierProvider<ProfileController, Profile>(ProfileController.new);
