import 'dart:math';

import '../history/run_record.dart';
import '../stats/stats_math.dart';

enum ChallengeType { distance, runs, minutes }

extension ChallengeTypeText on ChallengeType {
  String get label => switch (this) {
        ChallengeType.distance => 'Toplam mesafe',
        ChallengeType.runs => 'Koşu sayısı',
        ChallengeType.minutes => 'Toplam süre',
      };

  String get unit => switch (this) {
        ChallengeType.distance => 'km',
        ChallengeType.runs => 'koşu',
        ChallengeType.minutes => 'dk',
      };

  String format(double value) => switch (this) {
        ChallengeType.distance => '${value.toStringAsFixed(1)} km',
        ChallengeType.runs => '${value.round()} koşu',
        ChallengeType.minutes => '${value.round()} dk',
      };
}

class Friend {
  const Friend({required this.uid, required this.displayName});

  final String uid;
  final String displayName;
}

class Challenge {
  const Challenge({
    required this.id,
    required this.title,
    required this.type,
    required this.target,
    required this.start,
    required this.end,
    required this.creatorUid,
    required this.participantUids,
    required this.participantNames,
  });

  final String id;
  final String title;
  final ChallengeType type;
  final double target;

  /// Başlangıç ve bitiş günleri (ikisi de dahil).
  final DateTime start;
  final DateTime end;
  final String creatorUid;
  final List<String> participantUids;
  final Map<String, String> participantNames;

  bool isActive(DateTime now) {
    final d = dayOnly(now);
    return !d.isBefore(dayOnly(start)) && !d.isAfter(dayOnly(end));
  }

  bool hasEnded(DateTime now) => dayOnly(now).isAfter(dayOnly(end));

  factory Challenge.fromMap(String id, Map<String, dynamic> map) {
    final typeName = map['type'] as String? ?? '';
    final names = <String, String>{
      for (final e in ((map['participantNames'] as Map?) ?? const {}).entries)
        e.key as String: e.value as String,
    };
    return Challenge(
      id: id,
      title: map['title'] as String? ?? '',
      type: ChallengeType.values.firstWhere(
        (t) => t.name == typeName,
        orElse: () => ChallengeType.distance,
      ),
      target: (map['target'] as num?)?.toDouble() ?? 0,
      start: map['start'] as DateTime,
      end: map['end'] as DateTime,
      creatorUid: map['creatorUid'] as String? ?? '',
      participantUids: ((map['participantUids'] as List?) ?? const [])
          .map((e) => e as String)
          .toList(),
      participantNames: names,
    );
  }
}

/// Bir kişinin challenge penceresindeki ilerlemesi.
/// Pencere: başlangıç gününün 00:00'ından bitiş gününün sonuna kadar.
double challengeValue(
  ChallengeType type,
  List<RunRecord> records,
  DateTime start,
  DateTime end,
) {
  final from = dayOnly(start);
  final to = DateTime(end.year, end.month, end.day + 1);
  final inWindow = records.where(
    (r) => !r.startedAt.isBefore(from) && r.startedAt.isBefore(to),
  );
  switch (type) {
    case ChallengeType.distance:
      return inWindow.fold<double>(0, (s, r) => s + r.distanceMeters) / 1000;
    case ChallengeType.runs:
      return inWindow.length.toDouble();
    case ChallengeType.minutes:
      return inWindow.fold<int>(0, (s, r) => s + r.durationSeconds) / 60;
  }
}

/// Karışması kolay harfler (I, L, O) ve rakamlar (0, 1) çıkarılmış alfabe.
const _friendCodeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

String generateFriendCode(Random random, {int length = 6}) => String.fromCharCodes(
      List.generate(
        length,
        (_) => _friendCodeAlphabet.codeUnitAt(random.nextInt(_friendCodeAlphabet.length)),
      ),
    );

String normalizeFriendCode(String raw) => raw.trim().toUpperCase().replaceAll(' ', '');

String formatDay(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year}';
}
