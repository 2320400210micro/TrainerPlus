import 'dart:math' as math;

import '../plan/plan_generator.dart';

/// İki koordinat arasındaki mesafe (metre), Haversine formülü.
double haversineMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * earthRadius * math.asin(math.min(1, math.sqrt(a)));
}

/// "05:07" veya 1 saati geçince "1:05:07".
String formatDuration(int totalSeconds) {
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

/// Tempo (dk/km) "6:05" biçiminde; mesafe çok kısaysa "--:--".
String formatPace(double distanceMeters, int elapsedSeconds) {
  if (distanceMeters < 50 || elapsedSeconds <= 0) return '--:--';
  final secPerKm = elapsedSeconds / (distanceMeters / 1000);
  if (secPerKm > 3600) return '--:--';
  final m = secPerKm ~/ 60;
  final s = (secPerKm % 60).round();
  final adj = s == 60 ? (m + 1, 0) : (m, s);
  return '${adj.$1}:${adj.$2.toString().padLeft(2, '0')}';
}

/// Antrenmanın [elapsedSeconds] anında hangi parçada olunduğu; bittiyse null.
int? segmentIndexAt(Workout workout, int elapsedSeconds) {
  var start = 0;
  for (var i = 0; i < workout.segments.length; i++) {
    final end = start + workout.segments[i].minutes * 60;
    if (elapsedSeconds < end) return i;
    start = end;
  }
  return null;
}
