import 'package:flutter_test/flutter_test.dart';
import 'package:trainerplus/features/plan/plan_generator.dart';
import 'package:trainerplus/features/profile/profile.dart';

void main() {
  test('yeni başlayan için 8 hafta, haftada 3 antrenman üretilir', () {
    final plan = PlanGenerator.generate(const Profile());
    expect(plan.map((w) => w.week).toSet().length, 8);
    expect(plan.where((w) => w.week == 1).length, 3);
  });

  test('deneyimli seviye 7 haftalık plan alır', () {
    final plan = PlanGenerator.generate(
      const Profile(level: RunnerLevel.someExperience),
    );
    expect(plan.map((w) => w.week).toSet().length, 7);
  });

  test('ilk hafta 1 dk koşu + 2 dk yürüyüş x 8 içerir', () {
    final w = PlanGenerator.generate(const Profile()).first;
    expect(w.runMinutes, 8);
    expect(w.description, contains('8 x (1 dk koşu + 2 dk yürüyüş)'));
  });

  test('son hafta kesintisiz koşudur', () {
    final plan = PlanGenerator.generate(const Profile());
    final last = plan.last;
    expect(last.runMinutes, 25);
    expect(last.description, contains('kesintisiz koşu'));
  });

  test('haftalık gün sayısı 2-5 aralığına sınırlanır', () {
    final plan = PlanGenerator.generate(const Profile(daysPerWeek: 9));
    expect(plan.where((w) => w.week == 1).length, 5);
  });
}
