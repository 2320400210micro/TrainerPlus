import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../history/history_controller.dart';
import '../history/history_screen.dart';
import '../history/run_record.dart';
import '../run/run_math.dart';
import 'stats_math.dart';

/// Koşulan günlerin işaretli olduğu aylık takvim.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    return history.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Takvim yüklenemedi: $e')),
      data: (records) => _content(context, records),
    );
  }

  Widget _content(BuildContext context, List<RunRecord> records) {
    final textTheme = Theme.of(context).textTheme;
    final dayRuns = records.where((r) => sameDay(r.startedAt, _selected)).toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final now = DateTime.now();

    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        TableCalendar<RunRecord>(
          firstDay: DateTime(2020),
          lastDay: DateTime(now.year + 5, 12, 31),
          focusedDay: _focused,
          startingDayOfWeek: StartingDayOfWeek.monday,
          availableCalendarFormats: const {CalendarFormat.month: 'Ay'},
          selectedDayPredicate: (d) => isSameDay(_selected, d),
          eventLoader: (day) => records.where((r) => sameDay(r.startedAt, day)).toList(),
          onDaySelected: (selected, focused) => setState(() {
            _selected = selected;
            _focused = focused;
          }),
          onPageChanged: (focused) => _focused = focused,
          headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
          calendarBuilders: CalendarBuilders(
            headerTitleBuilder: (context, day) => Center(
              child: Text(
                '${monthLong[day.month - 1]} ${day.year}',
                style: textTheme.titleMedium,
              ),
            ),
            dowBuilder: (context, day) => Center(
              child: Text(weekdayShort[day.weekday - 1], style: textTheme.bodySmall),
            ),
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            '${_selected.day} ${monthLong[_selected.month - 1]} ${_selected.year}',
            style: textTheme.titleMedium,
          ),
        ),
        if (dayRuns.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Bu günde kayıtlı koşu yok.'),
          ),
        for (final r in dayRuns)
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${r.score}')),
              title: Text(r.isPlanned
                  ? '${r.week}. hafta · ${r.day}. antrenman'
                  : 'Serbest koşu'),
              subtitle: Text(
                '${formatDuration(r.durationSeconds)} · '
                '${(r.distanceMeters / 1000).toStringAsFixed(2)} km'
                '${r.note.isEmpty ? '' : '\n${r.note}'}',
              ),
              isThreeLine: r.note.isNotEmpty,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => RunDetailScreen(recordId: r.id)),
              ),
            ),
          ),
      ],
    );
  }
}
