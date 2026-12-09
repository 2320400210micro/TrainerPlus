import 'package:flutter/material.dart';

import '../stats/calendar_screen.dart';
import '../stats/stats_screen.dart';
import 'plan_screen.dart';

/// Plan sekmesi: antrenman planı, takvim ve istatistikler.
class PlanHubScreen extends StatelessWidget {
  const PlanHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: 'Plan'),
              Tab(text: 'Takvim'),
              Tab(text: 'İstatistik'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                PlanScreen(),
                CalendarScreen(),
                StatsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
