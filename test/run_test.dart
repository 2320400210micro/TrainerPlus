import 'package:flutter_test/flutter_test.dart';
import 'package:trainerplus/features/plan/plan_generator.dart';
import 'package:trainerplus/features/profile/profile.dart';
import 'package:trainerplus/features/run/run_math.dart';
import 'package:trainerplus/features/run/voice_coach.dart';

void main() {
  group('run_math', () {
    test('Haversine: aynı nokta 0 m', () {
      expect(haversineMeters(41.0, 29.0, 41.0, 29.0), closeTo(0, 0.001));
    });

    test('Haversine: 1 derece enlem yaklaşık 111 km', () {
      expect(haversineMeters(0, 0, 1, 0), closeTo(111195, 300));
    });

    test('süre biçimi', () {
      expect(formatDuration(65), '01:05');
      expect(formatDuration(3725), '1:02:05');
    });

    test('tempo biçimi', () {
      expect(formatPace(1000, 360), '6:00');
      expect(formatPace(10, 60), '--:--');
    });
  });

  group('CoachSchedule', () {
    final workout = PlanGenerator.generate(const Profile()).first;

    test('antrenman başında ısınma yönlendirmesi gelir', () {
      final s = CoachSchedule.forWorkout(workout);
      final first = s.popDue(0);
      expect(first.single, contains('Isınma'));
    });

    test('ilk koşu parçası 5 dk sonra başlar', () {
      final s = CoachSchedule.forWorkout(workout);
      s.popDue(0);
      expect(s.popDue(299), isEmpty);
      expect(s.popDue(300).single, contains('Koşmaya başla'));
    });

    test('yönlendirmeler yalnızca bir kez söylenir', () {
      final s = CoachSchedule.forWorkout(workout);
      expect(s.popDue(0), isNotEmpty);
      expect(s.popDue(0), isEmpty);
    });

    test('son yönlendirme tamamlama mesajıdır', () {
      final s = CoachSchedule.forWorkout(workout);
      expect(s.cues.last.atSecond, workout.totalMinutes * 60);
      expect(s.cues.last.text, contains('tamamlandı'));
    });

    test('serbest koşuda 5. dakikada bilgi verilir', () {
      final s = CoachSchedule.freeRun();
      s.popDue(0);
      expect(s.popDue(300).single, contains('5 dakika'));
    });
  });
}
