import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'run_record.dart';

class HistoryController extends AsyncNotifier<List<RunRecord>> {
  static const _key = 'history.runs';

  @override
  Future<List<RunRecord>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const <String>[];
    final records = <RunRecord>[];
    for (final s in raw) {
      try {
        records.add(RunRecord.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // Bozuk kaydı atla.
      }
    }
    records.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return records;
  }

  Future<void> add(RunRecord record) async {
    final current = await future;
    await _save([record, ...current]);
  }

  Future<void> remove(String id) async {
    final current = await future;
    await _save(current.where((r) => r.id != id).toList());
  }

  Future<void> updateNote(String id, {required String note, required RunMood mood}) async {
    final current = await future;
    await _save([
      for (final r in current) r.id == id ? r.copyWith(note: note, mood: mood) : r,
    ]);
  }

  Future<void> _save(List<RunRecord> records) async {
    records.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      [for (final r in records) jsonEncode(r.toJson())],
    );
    state = AsyncData(records);
  }
}

final historyProvider =
    AsyncNotifierProvider<HistoryController, List<RunRecord>>(HistoryController.new);

/// Tamamlanan planlı antrenmanlar: "hafta-gün" anahtarlarıyla.
final completedWorkoutsProvider = Provider<Set<String>>((ref) {
  final records = ref.watch(historyProvider).valueOrNull ?? const <RunRecord>[];
  return {
    for (final r in records)
      if (r.isPlanned) '${r.week}-${r.day}',
  };
});
