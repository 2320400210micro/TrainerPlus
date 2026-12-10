import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trainerplus/core/firebase_bootstrap.dart';
import 'package:trainerplus/features/history/run_record.dart';
import 'package:trainerplus/features/home/training_home_screen.dart';
import 'package:trainerplus/features/plan/plan_generator.dart';
import 'package:trainerplus/features/profile/profile.dart';
import 'package:trainerplus/features/score/run_score.dart';
import 'package:trainerplus/main.dart';

RunRecord _record(DateTime at, double meters, {int? week, int? day}) => RunRecord(
      id: at.microsecondsSinceEpoch.toString(),
      startedAt: at,
      durationSeconds: 1800,
      distanceMeters: meters,
      week: week,
      day: day,
      feeling: EffortFeeling.comfortable,
      mood: RunMood.good,
      score: 70,
    );

/// 360 x 1000 mantıksal piksellik bir telefon ekranı.
void _usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Ana ekran listesinde [finder] görünene kadar kaydırır.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.dragUntilVisible(
    finder,
    find.byType(ListView).first,
    const Offset(0, -300),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [firebaseReadyProvider.overrideWithValue(false)],
      child: const TrainerPlusApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('yardımcı işlevler', () {
    test('formatKm Türkçe ondalık virgülü kullanır', () {
      expect(formatKm(0), '0,00');
      expect(formatKm(5280), '5,28');
      expect(formatKm(72720), '72,72');
    });

    test('formatDateShort gün.ay.yıl', () {
      expect(formatDateShort(DateTime(2026, 12, 6, 8, 30)), '06.12.2026');
    });

    test('nextWorkout tamamlanmamış ilk antrenmanı verir', () {
      final plan = PlanGenerator.generate(const Profile());
      expect(nextWorkout(plan, {}), same(plan.first));
      final next = nextWorkout(plan, {'1-1'})!;
      expect(next.week, 1);
      expect(next.day, 2);
    });

    test('nextWorkout plan bitince null döner', () {
      final plan = PlanGenerator.generate(const Profile());
      final all = {for (final w in plan) '${w.week}-${w.day}'};
      expect(nextWorkout(plan, all), isNull);
    });
  });

  group('ana ekran', () {
    testWidgets('kayıt yokken boş durumu gösterir', (tester) async {
      SharedPreferences.setMockInitialValues({});
      _usePhone(tester);
      await _pumpApp(tester);

      expect(find.text('Antrenmanlar'), findsWidgets);
      expect(find.text('0,00'), findsOneWidget);
      expect(find.text('Toplam mesafe'), findsOneWidget);
      expect(find.text('Plan Antrenmanı'), findsOneWidget);
      expect(find.text('Serbest Koşu'), findsOneWidget);
      expect(find.text('İlk antrenmanına hazır mısın?'), findsOneWidget);
      expect(find.text('Antrenman geçmişi'), findsOneWidget);
      await _scrollTo(tester, find.textContaining('Henüz antrenman yok'));
      expect(find.textContaining('Henüz antrenman yok'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kayıtlı koşular toplam mesafeye ve listeye yansır', (tester) async {
      SharedPreferences.setMockInitialValues({
        'history.runs': [
          jsonEncode(_record(DateTime(2026, 12, 6, 8), 5280).toJson()),
          jsonEncode(_record(DateTime(2026, 12, 3, 8), 7030, week: 1, day: 2).toJson()),
        ],
      });
      _usePhone(tester);
      await _pumpApp(tester);

      expect(find.text('12,31'), findsOneWidget); // toplam
      // Planın 1. haftası 2. antrenmanı yapıldığı için "ilk antrenman" başlığı yok.
      expect(find.text('İlk antrenmanına hazır mısın?'), findsNothing);
      expect(find.text('Sıradaki antrenman'), findsOneWidget);

      await _scrollTo(tester, find.text('5,28'));
      expect(find.text('5,28'), findsOneWidget);
      expect(find.text('7,03', skipOffstage: false), findsOneWidget);
      expect(find.text('06.12.2026', skipOffstage: false), findsOneWidget);
      expect(find.text('03.12.2026', skipOffstage: false), findsOneWidget);
      expect(find.text('1. hafta · 2. antrenman', skipOffstage: false), findsOneWidget);
      expect(find.textContaining('Henüz antrenman yok', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mod seçici değişir', (tester) async {
      SharedPreferences.setMockInitialValues({});
      _usePhone(tester);
      await _pumpApp(tester);

      await tester.tap(find.text('Serbest Koşu'));
      await tester.pumpAndSettle();
      expect(find.text('Serbest Koşu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('alt menüyle sekmeler arasında gezinilir', (tester) async {
      SharedPreferences.setMockInitialValues({});
      _usePhone(tester);
      await _pumpApp(tester);

      await tester.tap(find.text('Sosyal'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Firebase bağlantısı gerekiyor'), findsOneWidget);

      await tester.tap(find.text('Ben'));
      await tester.pumpAndSettle();
      expect(find.text('Profil'), findsOneWidget);

      await tester.tap(find.text('Antrenmanlar'));
      await tester.pumpAndSettle();
      expect(find.text('Toplam mesafe'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dar ekranda taşma olmaz', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(960, 2000); // 320 x 667
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await _pumpApp(tester);

      expect(tester.takeException(), isNull);
    });
  });
}
