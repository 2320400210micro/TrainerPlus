import '../history/run_record.dart';

const weekdayShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

const monthShort = [
  'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
  'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
];

const monthLong = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

enum StatsPeriod { week, month, year }

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Grafikte tek bir sütunu (gün veya ay) temsil eden toplam.
class Bucket {
  Bucket({required this.label, required this.start, required this.end});

  final String label;

  /// Dahil.
  final DateTime start;

  /// Hariç.
  final DateTime end;

  int runs = 0;
  int seconds = 0;
  double distanceMeters = 0;

  double get distanceKm => distanceMeters / 1000;
  double get minutes => seconds / 60;
}

/// [period] için sütunları üretir ve kayıtları yerleştirir.
/// - Hafta: bu haftanın pazartesi-pazar günleri
/// - Ay: bu ayın günleri
/// - Yıl: bu yılın 12 ayı
List<Bucket> buildBuckets(List<RunRecord> records, StatsPeriod period, DateTime now) {
  final buckets = <Bucket>[];
  switch (period) {
    case StatsPeriod.week:
      final today = dayOnly(now);
      final monday = DateTime(today.year, today.month, today.day - (today.weekday - 1));
      for (var i = 0; i < 7; i++) {
        final start = DateTime(monday.year, monday.month, monday.day + i);
        buckets.add(Bucket(
          label: weekdayShort[i],
          start: start,
          end: DateTime(start.year, start.month, start.day + 1),
        ));
      }
    case StatsPeriod.month:
      final days = DateTime(now.year, now.month + 1, 0).day;
      for (var d = 1; d <= days; d++) {
        buckets.add(Bucket(
          label: '$d',
          start: DateTime(now.year, now.month, d),
          end: DateTime(now.year, now.month, d + 1),
        ));
      }
    case StatsPeriod.year:
      for (var m = 1; m <= 12; m++) {
        buckets.add(Bucket(
          label: monthShort[m - 1],
          start: DateTime(now.year, m, 1),
          end: DateTime(now.year, m + 1, 1),
        ));
      }
  }

  for (final r in records) {
    for (final b in buckets) {
      if (!r.startedAt.isBefore(b.start) && r.startedAt.isBefore(b.end)) {
        b.runs++;
        b.seconds += r.durationSeconds;
        b.distanceMeters += r.distanceMeters;
        break;
      }
    }
  }
  return buckets;
}

class Totals {
  const Totals({required this.runs, required this.seconds, required this.distanceMeters});

  final int runs;
  final int seconds;
  final double distanceMeters;

  double get distanceKm => distanceMeters / 1000;
}

Totals totalsOf(List<Bucket> buckets) => Totals(
      runs: buckets.fold(0, (s, b) => s + b.runs),
      seconds: buckets.fold(0, (s, b) => s + b.seconds),
      distanceMeters: buckets.fold(0.0, (s, b) => s + b.distanceMeters),
    );

/// Art arda koşulan gün sayısı. Bugün koşulmadıysa dünden geriye sayılır
/// (bugün henüz bitmediği için seri bozulmuş sayılmaz).
int currentStreak(List<RunRecord> records, DateTime now) {
  final days = {for (final r in records) dayOnly(r.startedAt)};
  var cursor = dayOnly(now);
  if (!days.contains(cursor)) {
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return streak;
}

/// En eski → en yeni sırada son [count] koşunun puanları.
List<int> recentScores(List<RunRecord> records, {int count = 10}) {
  final sorted = [...records]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  final tail = sorted.length > count ? sorted.sublist(sorted.length - count) : sorted;
  return [for (final r in tail) r.score];
}
