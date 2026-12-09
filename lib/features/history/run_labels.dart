import 'package:flutter/material.dart';

import '../score/run_score.dart';
import 'run_record.dart';

extension EffortFeelingText on EffortFeeling {
  String get label => switch (this) {
        EffortFeeling.tooEasy => 'Çok kolaydı',
        EffortFeeling.comfortable => 'Rahattı',
        EffortFeeling.challenging => 'Zorlayıcıydı',
        EffortFeeling.tooHard => 'Çok zordu',
      };
}

extension RunMoodText on RunMood {
  String get label => switch (this) {
        RunMood.great => 'Harika',
        RunMood.good => 'İyi',
        RunMood.okay => 'Normal',
        RunMood.tired => 'Yorgun',
      };

  IconData get icon => switch (this) {
        RunMood.great => Icons.sentiment_very_satisfied,
        RunMood.good => Icons.sentiment_satisfied,
        RunMood.okay => Icons.sentiment_neutral,
        RunMood.tired => Icons.sentiment_dissatisfied,
      };
}
