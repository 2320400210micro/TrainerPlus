import 'routine_models.dart';

/// Rehberli programın zaman mantığı. Platform bağımlılığı yoktur; her saniye
/// [tick] çağrılır ve söylenmesi gereken yönlendirmeleri döndürür.
class RoutineSession {
  RoutineSession(this.routine)
      : assert(routine.exercises.isNotEmpty),
        secondsLeft = routine.exercises.first.durationSeconds;

  final Routine routine;
  int index = 0;
  int secondsLeft;
  bool finished = false;

  Exercise get current => routine.exercises[index];

  bool get isLast => index == routine.exercises.length - 1;

  /// perSide ise şu an hangi taraftayız: 1 (ilk) veya 2 (ikinci); değilse null.
  int? get side {
    if (!current.perSide) return null;
    return secondsLeft > current.durationSeconds ~/ 2 ? 1 : 2;
  }

  List<String> start() => [_intro(current)];

  List<String> tick() {
    if (finished) return const [];
    secondsLeft--;
    final cues = <String>[];
    if (current.perSide &&
        current.durationSeconds >= 2 &&
        secondsLeft == current.durationSeconds ~/ 2) {
      cues.add('Tarafı değiştir.');
    }
    if (secondsLeft <= 0) {
      cues.addAll(next());
    }
    return cues;
  }

  List<String> next() {
    if (isLast) {
      finished = true;
      secondsLeft = 0;
      return const ['Program tamamlandı. Tebrikler!'];
    }
    index++;
    secondsLeft = current.durationSeconds;
    return [_intro(current)];
  }

  List<String> previous() {
    finished = false;
    if (index > 0) index--;
    secondsLeft = current.durationSeconds;
    return [_intro(current)];
  }

  String _intro(Exercise e) {
    final side = e.perSide ? ' Her iki taraf için.' : '';
    return '${e.name}. ${e.durationSeconds} saniye.$side';
  }
}
