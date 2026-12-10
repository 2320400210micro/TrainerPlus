import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../history/history_controller.dart';
import '../history/history_screen.dart';
import '../history/run_record.dart';
import '../plan/plan_generator.dart';
import '../plan/plan_hub_screen.dart';
import '../plan/plan_screen.dart';
import '../routines/routines_screen.dart';
import '../run/run_controller.dart';
import '../run/run_math.dart';
import '../run/run_screen.dart';
import '../stats/stats_screen.dart';

/// Ana ekrandaki başlat düğmesinin hangi antrenmanı başlatacağı.
enum HomeMode { plan, free }

class HomeModeController extends Notifier<HomeMode> {
  @override
  HomeMode build() => HomeMode.plan;

  void select(HomeMode mode) => state = mode;
}

final homeModeProvider =
    NotifierProvider<HomeModeController, HomeMode>(HomeModeController.new);

/// 5280 m → "5,28" (Türkçe ondalık virgülü).
String formatKm(double meters) => (meters / 1000).toStringAsFixed(2).replaceAll('.', ',');

/// "06.12.2026"
String formatDateShort(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year}';
}

/// Planda henüz tamamlanmamış ilk antrenman; hepsi bittiyse null.
Workout? nextWorkout(List<Workout> plan, Set<String> done) {
  for (final w in plan) {
    if (!done.contains('${w.week}-${w.day}')) return w;
  }
  return null;
}

void _push(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

class _TitledPage extends StatelessWidget {
  const _TitledPage({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: child),
    );
  }
}

class TrainingHomeScreen extends ConsumerWidget {
  const TrainingHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(historyProvider).valueOrNull ?? const <RunRecord>[];
    final plan = ref.watch(planProvider).valueOrNull ?? const <Workout>[];
    final done = ref.watch(completedWorkoutsProvider);
    final mode = ref.watch(homeModeProvider);
    final run = ref.watch(runControllerProvider);

    final next = nextWorkout(plan, done);
    final totalMeters = records.fold<double>(0, (s, r) => s + r.distanceMeters);

    void start() {
      final workout = mode == HomeMode.plan ? next : null;
      if (run.status != RunStatus.idle) {
        _push(context, const RunScreen());
      } else {
        _push(context, RunScreen(workout: workout, autoStart: true));
      }
    }

    void openPlan() => _push(
          context,
          const _TitledPage(title: 'Plan ve takvim', child: PlanHubScreen()),
        );

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Hero(
          totalMeters: totalMeters,
          mode: mode,
          run: run,
          onModeChanged: (m) => ref.read(homeModeProvider.notifier).select(m),
          onStart: start,
          onAdd: () => _showAddSheet(context, ref, openPlan: openPlan),
          onSettings: () => _showSettingsSheet(context),
          onGoals: openPlan,
          onTotal: () => _push(
            context,
            const _TitledPage(title: 'İstatistikler', child: StatsScreen()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _PlanCard(
            next: next,
            planReady: plan.isNotEmpty,
            anyDone: done.isNotEmpty,
            onTap: openPlan,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 16, 12),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Antrenman geçmişi',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _push(context, const HistoryScreen()),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Tümü', style: TextStyle(color: AppColors.muted)),
                      Icon(Icons.chevron_right, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _HistoryCard(records: records),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

// --- Üst bölüm --------------------------------------------------------------

class _Hero extends StatelessWidget {
  const _Hero({
    required this.totalMeters,
    required this.mode,
    required this.run,
    required this.onModeChanged,
    required this.onStart,
    required this.onAdd,
    required this.onSettings,
    required this.onGoals,
    required this.onTotal,
  });

  final double totalMeters;
  final HomeMode mode;
  final RunState run;
  final ValueChanged<HomeMode> onModeChanged;
  final VoidCallback onStart;
  final VoidCallback onAdd;
  final VoidCallback onSettings;
  final VoidCallback onGoals;
  final VoidCallback onTotal;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final active = run.status != RunStatus.idle;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A2623), AppColors.background],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.8, -0.1),
                  radius: 0.9,
                  colors: [AppColors.glow, AppColors.glowClear],
                ),
              ),
            ),
          ),
          const Positioned(
            right: -40,
            top: 110,
            child: Icon(Icons.directions_run, size: 280, color: AppColors.accentFaint),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, top + 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Antrenmanlar',
                        style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
                      ),
                    ),
                    _CircleButton(icon: Icons.add, tooltip: 'Menü', onTap: onAdd),
                  ],
                ),
                const SizedBox(height: 16),
                _ModePill(mode: mode, onChanged: onModeChanged),
                const SizedBox(height: 28),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatKm(totalMeters),
                      style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'km',
                      style: TextStyle(fontSize: 20, color: AppColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onTotal,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Toplam mesafe'),
                        SizedBox(width: 2),
                        Icon(Icons.chevron_right, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _CircleButton(
                      icon: Icons.settings,
                      tooltip: 'Ayarlar',
                      size: 56,
                      onTap: onSettings,
                    ),
                    _StartButton(active: active, onTap: onStart),
                    _CircleButton(
                      icon: Icons.flag,
                      tooltip: 'Plan ve hedefler',
                      size: 56,
                      onTap: onGoals,
                    ),
                  ],
                ),
                if (active) ...[
                  const SizedBox(height: 18),
                  Center(child: _ActiveBanner(run: run, onTap: onStart)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({required this.mode, required this.onChanged});

  final HomeMode mode;
  final ValueChanged<HomeMode> onChanged;

  static const _labels = {
    HomeMode.plan: 'Plan Antrenmanı',
    HomeMode.free: 'Serbest Koşu',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          for (final m in HomeMode.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: m == mode,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(m),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: m == mode ? AppColors.glassFillStrong : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text(
                      _labels[m]!,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: m == mode ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 48,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.cardHigh,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: size * 0.48),
          ),
        ),
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: active ? 'Koşuya dön' : 'Antrenmanı başlat',
      excludeSemantics: true,
      child: Container(
        width: 132,
        height: 132,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.accent,
          boxShadow: [
            BoxShadow(color: Color(0x66FF8A00), blurRadius: 36, spreadRadius: 2),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: const Center(
              child: Icon(Icons.directions_run, size: 60, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveBanner extends StatelessWidget {
  const _ActiveBanner({required this.run, required this.onTap});

  final RunState run;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = switch (run.status) {
      RunStatus.running => 'Koşu devam ediyor · ${formatDuration(run.elapsedSeconds)}',
      RunStatus.paused => 'Duraklatıldı · ${formatDuration(run.elapsedSeconds)}',
      RunStatus.finished => 'Koşu bitti · kaydetmek için dokun',
      RunStatus.idle => '',
    };
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.circle, size: 10, color: AppColors.accent),
            const SizedBox(width: 8),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    );
  }
}

// --- Plan kartı -------------------------------------------------------------

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.next,
    required this.planReady,
    required this.anyDone,
    required this.onTap,
  });

  final Workout? next;
  final bool planReady;
  final bool anyDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String title;
    final String subtitle;
    if (!planReady) {
      title = 'Planın hazırlanıyor';
      subtitle = 'Birazdan burada görünecek.';
    } else if (next == null) {
      title = 'Planı tamamladın!';
      subtitle = 'Harika iş. Profilinden seviyeni veya hedefini güncelleyebilirsin.';
    } else {
      title = anyDone ? 'Sıradaki antrenman' : 'İlk antrenmanına hazır mısın?';
      subtitle = '${next!.week}. hafta · ${next!.day}. antrenman · ${next!.totalMinutes} dk\n'
          '${next!.description}';
    }

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(subtitle, style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 14),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Planı gör',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right, color: AppColors.accent),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.event_note, size: 64, color: AppColors.accentFaint),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Geçmiş listesi ---------------------------------------------------------

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.records});

  final List<RunRecord> records;

  @override
  Widget build(BuildContext context) {
    final shown = records.take(5).toList();
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: shown.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Henüz antrenman yok. Başlat düğmesine dokunarak ilk koşunu kaydet.',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < shown.length; i++) ...[
                  _HistoryRow(record: shown[i]),
                  if (i < shown.length - 1)
                    const Divider(
                      height: 1,
                      indent: 88,
                      endIndent: 16,
                      color: AppColors.divider,
                    ),
                ],
              ],
            ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.record});

  final RunRecord record;

  @override
  Widget build(BuildContext context) {
    final title = record.isPlanned
        ? '${record.week}. hafta · ${record.day}. antrenman'
        : 'Serbest Koşu';
    return InkWell(
      onTap: () => _push(context, RunDetailScreen(recordId: record.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent,
              ),
              child: const Icon(Icons.directions_run, size: 30, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, color: AppColors.muted),
                  ),
                  const SizedBox(height: 2),
                  // Dar ekranda veya büyük yazı boyutunda taşmak yerine küçülür.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          formatKm(record.distanceMeters),
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'km',
                          style: TextStyle(fontSize: 15, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Text(
              formatDateShort(record.startedAt),
              style: const TextStyle(color: AppColors.muted),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

// --- Alt sayfalar -----------------------------------------------------------

void _showAddSheet(
  BuildContext context,
  WidgetRef ref, {
  required VoidCallback openPlan,
}) {
  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.directions_run),
            title: const Text('Serbest koşu başlat'),
            onTap: () {
              Navigator.pop(sheetContext);
              ref.read(homeModeProvider.notifier).select(HomeMode.free);
              _push(context, const RunScreen(autoStart: true));
            },
          ),
          ListTile(
            leading: const Icon(Icons.self_improvement),
            title: const Text('Isınma ve esneme programları'),
            onTap: () {
              Navigator.pop(sheetContext);
              _push(context, const RoutinesScreen());
            },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month),
            title: const Text('Plan, takvim ve istatistikler'),
            onTap: () {
              Navigator.pop(sheetContext);
              openPlan();
            },
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Tüm antrenman geçmişi'),
            onTap: () {
              Navigator.pop(sheetContext);
              _push(context, const HistoryScreen());
            },
          ),
        ],
      ),
    ),
  );
}

void _showSettingsSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends ConsumerStatefulWidget {
  const _SettingsSheet();

  @override
  ConsumerState<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<_SettingsSheet> {
  late bool _voice = ref.read(runControllerProvider.notifier).voiceEnabled;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            title: const Text('Sesli koç'),
            subtitle: const Text('Geçişleri, molaları ve su hatırlatmalarını sesli söyler'),
            value: _voice,
            onChanged: (v) {
              setState(() => _voice = v);
              ref.read(runControllerProvider.notifier).setVoiceEnabled(v);
            },
          ),
          ListTile(
            leading: const Icon(Icons.self_improvement),
            title: const Text('Isınma ve esneme programları'),
            onTap: () {
              final nav = Navigator.of(context);
              nav.pop();
              nav.push(MaterialPageRoute<void>(builder: (_) => const RoutinesScreen()));
            },
          ),
        ],
      ),
    );
  }
}
