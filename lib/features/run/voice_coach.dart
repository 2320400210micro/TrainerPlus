import 'package:flutter_tts/flutter_tts.dart';

import '../plan/plan_generator.dart';

/// Belirli bir saniyede söylenecek yönlendirme.
class CoachCue {
  const CoachCue(this.atSecond, this.text);

  final int atSecond;
  final String text;
}

/// Sesli yönlendirmelerin zaman çizelgesi. Hiçbir platform bağımlılığı yoktur.
class CoachSchedule {
  CoachSchedule(List<CoachCue> cues)
      : _cues = ([...cues]..sort((a, b) => a.atSecond.compareTo(b.atSecond)));

  final List<CoachCue> _cues;
  int _next = 0;

  List<CoachCue> get cues => List.unmodifiable(_cues);

  /// [elapsedSeconds] anına kadar gelmiş ve henüz söylenmemiş yönlendirmeleri verir.
  List<String> popDue(int elapsedSeconds) {
    final due = <String>[];
    while (_next < _cues.length && _cues[_next].atSecond <= elapsedSeconds) {
      due.add(_cues[_next].text);
      _next++;
    }
    return due;
  }

  /// Planlı antrenman için: parça geçişleri, yarı yol, su hatırlatması ve bitiş.
  factory CoachSchedule.forWorkout(
    Workout workout, {
    int hydrationEveryMinutes = 10,
  }) {
    final cues = <CoachCue>[];
    final totalSeconds = workout.totalMinutes * 60;
    var start = 0;
    var lastHydration = 0;
    final lastIndex = workout.segments.length - 1;

    for (var i = 0; i < workout.segments.length; i++) {
      final seg = workout.segments[i];
      final String text;
      if (i == 0) {
        text = 'Isınma yürüyüşüne başla. ${seg.minutes} dakika.';
      } else if (i == lastIndex) {
        text = 'Soğuma yürüyüşü. ${seg.minutes} dakika, nefesini sakinleştir.';
      } else if (seg.isRun) {
        text = 'Koşmaya başla. ${seg.minutes} dakika.';
      } else {
        var t = 'Yürüyüşe geç. ${seg.minutes} dakika.';
        if (start - lastHydration >= hydrationEveryMinutes * 60) {
          t += ' Su içmeyi unutma.';
          lastHydration = start;
        }
        text = t;
      }
      cues.add(CoachCue(start, text));
      start += seg.minutes * 60;
    }

    if (totalSeconds >= 20 * 60) {
      cues.add(CoachCue(totalSeconds ~/ 2, 'Antrenmanın yarısını geçtin. Böyle devam!'));
    }
    cues.add(CoachCue(totalSeconds, 'Antrenman tamamlandı. Harika iş çıkardın!'));
    return CoachSchedule(cues);
  }

  /// Serbest koşu için: düzenli süre bilgisi ve su hatırlatması.
  factory CoachSchedule.freeRun({
    int infoEveryMinutes = 5,
    int hydrationEveryMinutes = 15,
    int maxMinutes = 180,
  }) {
    final cues = <CoachCue>[const CoachCue(0, 'Koşu başladı. Rahat bir tempoyla başla.')];
    for (var m = infoEveryMinutes; m <= maxMinutes; m += infoEveryMinutes) {
      var text = '$m dakika oldu.';
      if (m % hydrationEveryMinutes == 0) text += ' Su içmeyi unutma.';
      cues.add(CoachCue(m * 60, text));
    }
    return CoachSchedule(cues);
  }
}

/// Metni sesli okuyan arayüz; testlerde sahte bir uygulama kullanılabilir.
abstract class Speaker {
  Future<void> speak(String text);
  Future<void> stop();
}

class TtsSpeaker implements Speaker {
  TtsSpeaker() {
    _init = _setup();
  }

  final FlutterTts _tts = FlutterTts();
  late final Future<void> _init;

  Future<void> _setup() async {
    try {
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.5);
    } catch (_) {
      // Dil desteklenmiyorsa cihazın varsayılanı kullanılır.
    }
  }

  @override
  Future<void> speak(String text) async {
    await _init;
    await _tts.speak(text);
  }

  @override
  Future<void> stop() => _tts.stop();
}
