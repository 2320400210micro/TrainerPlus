import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../history/history_controller.dart';
import '../history/run_record.dart';
import '../profile/profile.dart';
import '../run/run_math.dart';
import 'stats_math.dart';

enum _Metric { distance, duration }

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  StatsPeriod _period = StatsPeriod.week;
  _Metric _metric = _Metric.distance;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    return history.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Veriler yüklenemedi: $e')),
      data: (records) => _content(context, records, profile),
    );
  }

  Widget _content(BuildContext context, List<RunRecord> records, Profile? profile) {
    final now = DateTime.now();
    final textTheme = Theme.of(context).textTheme;
    final buckets = buildBuckets(records, _period, now);
    final totals = totalsOf(buckets);
    final weekTotals = totalsOf(buildBuckets(records, StatsPeriod.week, now));
    final goal = profile?.daysPerWeek ?? 3;
    final streak = currentStreak(records, now);
    final scores = recentScores(records);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('İstatistikler', style: textTheme.headlineMedium),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bu hafta: ${weekTotals.runs} / $goal koşu', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: goal == 0 ? 0 : (weekTotals.runs / goal).clamp(0.0, 1.0),
                ),
                const SizedBox(height: 8),
                Text(
                  streak > 0
                      ? '$streak günlük koşu serisi'
                      : 'Bugün koşarak yeni bir seri başlatabilirsin.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<StatsPeriod>(
          segments: const [
            ButtonSegment(value: StatsPeriod.week, label: Text('Hafta')),
            ButtonSegment(value: StatsPeriod.month, label: Text('Ay')),
            ButtonSegment(value: StatsPeriod.year, label: Text('Yıl')),
          ],
          selected: {_period},
          onSelectionChanged: (s) => setState(() => _period = s.first),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _SummaryTile(label: 'Koşu', value: '${totals.runs}')),
            Expanded(
              child: _SummaryTile(
                label: 'Mesafe',
                value: '${totals.distanceKm.toStringAsFixed(1)} km',
              ),
            ),
            Expanded(
              child: _SummaryTile(label: 'Süre', value: formatDuration(totals.seconds)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Mesafe (km)'),
              selected: _metric == _Metric.distance,
              onSelected: (_) => setState(() => _metric = _Metric.distance),
            ),
            ChoiceChip(
              label: const Text('Süre (dk)'),
              selected: _metric == _Metric.duration,
              onSelected: (_) => setState(() => _metric = _Metric.duration),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: totals.runs == 0
              ? const Center(child: Text('Bu dönemde kayıtlı koşu yok.'))
              : _BarChartView(buckets: buckets, period: _period, metric: _metric),
        ),
        const SizedBox(height: 24),
        Text('Son koşuların puanı', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: scores.length < 2
              ? const Center(child: Text('Puan grafiği için en az 2 koşu gerekli.'))
              : _ScoreChart(scores: scores),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Text(value, style: textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(label, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _BarChartView extends StatelessWidget {
  const _BarChartView({
    required this.buckets,
    required this.period,
    required this.metric,
  });

  final List<Bucket> buckets;
  final StatsPeriod period;
  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final barWidth = switch (period) {
      StatsPeriod.week => 18.0,
      StatsPeriod.month => 6.0,
      StatsPeriod.year => 14.0,
    };

    double valueOf(Bucket b) => metric == _Metric.distance ? b.distanceKm : b.minutes;

    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= buckets.length) return const SizedBox.shrink();
                // Aylık görünümde sık etiketleri seyrelt.
                if (period == StatsPeriod.month && i != 0 && (i + 1) % 5 != 0) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(buckets[i].label, style: const TextStyle(fontSize: 11)),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < buckets.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: valueOf(buckets[i]),
                  width: barWidth,
                  color: color,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ScoreChart extends StatelessWidget {
  const _ScoreChart({required this.scores});

  final List<int> scores;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 32, interval: 25),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < scores.length; i++)
                FlSpot(i.toDouble(), scores[i].toDouble()),
            ],
            isCurved: true,
            color: color,
            barWidth: 3,
            dotData: const FlDotData(show: true),
          ),
        ],
      ),
    );
  }
}
