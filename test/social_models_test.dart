import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trainerplus/features/history/run_record.dart';
import 'package:trainerplus/features/score/run_score.dart';
import 'package:trainerplus/features/social/social_models.dart';

RunRecord _run(DateTime at, {int seconds = 1800, double meters = 3000}) => RunRecord(
      id: at.microsecondsSinceEpoch.toString(),
      startedAt: at,
      durationSeconds: seconds,
      distanceMeters: meters,
      feeling: EffortFeeling.comfortable,
      mood: RunMood.good,
      score: 70,
    );

void main() {
  final start = DateTime(2026, 12, 7);
  final end = DateTime(2026, 12, 13);

  final records = [
    _run(DateTime(2026, 12, 6, 23, 59), meters: 9000), // pencereden önce
    _run(DateTime(2026, 12, 7, 0, 0), seconds: 1200, meters: 2000), // ilk an dahil
    _run(DateTime(2026, 12, 10, 8), seconds: 1800, meters: 3500),
    _run(DateTime(2026, 12, 13, 23, 59), seconds: 600, meters: 1000), // son gün dahil
    _run(DateTime(2026, 12, 14, 0, 0), meters: 9000), // pencereden sonra
  ];

  group('challengeValue', () {
    test('mesafe: pencere içindeki koşular km olarak toplanır', () {
      expect(challengeValue(ChallengeType.distance, records, start, end), closeTo(6.5, 0.001));
    });

    test('koşu sayısı', () {
      expect(challengeValue(ChallengeType.runs, records, start, end), 3);
    });

    test('süre dakika olarak', () {
      expect(challengeValue(ChallengeType.minutes, records, start, end), closeTo(60, 0.001));
    });

    test('kayıt yoksa 0', () {
      expect(challengeValue(ChallengeType.distance, const [], start, end), 0);
    });
  });

  group('Challenge', () {
    final c = Challenge.fromMap('abc', {
      'title': 'Hafta yarışı',
      'type': 'runs',
      'target': 4,
      'start': start,
      'end': end,
      'creatorUid': 'u1',
      'participantUids': ['u1', 'u2'],
      'participantNames': {'u1': 'Ayşe', 'u2': 'Mehmet'},
    });

    test('alanlar doğru okunur', () {
      expect(c.id, 'abc');
      expect(c.type, ChallengeType.runs);
      expect(c.target, 4);
      expect(c.participantNames['u2'], 'Mehmet');
    });

    test('bilinmeyen ölçüt mesafeye düşer', () {
      final x = Challenge.fromMap('x', {
        'type': 'bilinmeyen',
        'start': start,
        'end': end,
      });
      expect(x.type, ChallengeType.distance);
    });

    test('aktiflik ve bitiş', () {
      expect(c.isActive(DateTime(2026, 12, 7, 0, 1)), isTrue);
      expect(c.isActive(DateTime(2026, 12, 13, 22)), isTrue);
      expect(c.isActive(DateTime(2026, 12, 6)), isFalse);
      expect(c.hasEnded(DateTime(2026, 12, 14, 1)), isTrue);
      expect(c.hasEnded(DateTime(2026, 12, 13, 23)), isFalse);
    });
  });

  group('arkadaş kodu', () {
    test('6 karakter ve karışabilecek karakterler yok', () {
      final random = Random(42);
      for (var i = 0; i < 200; i++) {
        final code = generateFriendCode(random);
        expect(code.length, 6);
        expect(RegExp(r'^[A-HJKMNP-Z2-9]{6}$').hasMatch(code), isTrue, reason: code);
      }
    });

    test('normalize: boşluk ve küçük harf temizlenir', () {
      expect(normalizeFriendCode('  ab c2d3 '), 'ABC2D3');
    });
  });

  test('ölçüt biçimleri', () {
    expect(ChallengeType.distance.format(12.345), '12.3 km');
    expect(ChallengeType.runs.format(3), '3 koşu');
    expect(ChallengeType.minutes.format(59.6), '60 dk');
  });
}
