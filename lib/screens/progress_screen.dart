import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../models/workout_session.dart';
import '../services/pr_tracker.dart';
import '../services/stats.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/metric.dart';
import '../widgets/weekly_bar_chart.dart';
import '../widgets/weight_section.dart';
import '../widgets/workin_ui.dart';
import 'settings_screen.dart';

enum _TrendPeriod { weekly, monthly }

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  _TrendPeriod _trendPeriod = _TrendPeriod.weekly;
  ActivityMetric _trendMetric = ActivityMetric.calories;
  int _balanceDays = 30;
  bool _showAllPrs = false;

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  void _showSessionDetail(
    BuildContext context,
    WorkoutSession session,
    List<WorkoutSession> allSessions,
  ) {
    HapticFeedback.selectionClick();
    final focus =
        session.focus ??
        programById(session.programId)?.focus ??
        BodyFocus.fullBody;
    final earlier = [
      for (final other in allSessions)
        if (other.id != session.id && other.startedAt.isBefore(session.startedAt))
          other,
    ];
    final prIds = {
      for (final pr in detectNewPrs(session, earlier)) pr.exerciseId,
    };

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final p = sheetContext.palette;
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    WorkinCategoryPill.focus(focus, palette: p),
                    const Spacer(),
                    Text(
                      formatDateTime(session.startedAt),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(session.programName, style: textTheme.headlineMedium),
                if (session.effort != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.permukaanTinggi,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        'Terasa: ${session.effort!.label}',
                        style: textTheme.labelSmall?.copyWith(
                          color: p.tintaPudar,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                WorkinCard(
                  showShadow: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: Metric(
                          value: formatNumber(session.calories),
                          label: 'kkal',
                          size: 28,
                        ),
                      ),
                      Expanded(
                        child: Metric(
                          value: formatClock(session.durationSeconds),
                          label: 'durasi',
                          size: 28,
                        ),
                      ),
                      Expanded(
                        child: Metric(
                          value: '${session.exercisesDone}',
                          label: 'gerakan',
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
                if (session.records.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('Catatan gerakan', style: textTheme.titleMedium),
                  const SizedBox(height: 10),
                  WorkinCard(
                    showShadow: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < session.records.length; i++) ...[
                          if (i > 0) const Divider(),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    session.records[i].exerciseName,
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (prIds.contains(
                                  session.records[i].exerciseId,
                                )) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.kunyit.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.emoji_events_rounded,
                                          size: 12,
                                          color: p.kunyit,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          'PR',
                                          style: textTheme.labelSmall?.copyWith(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: p.tinta,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  formatRecordValue(
                                    session.records[i].value,
                                    isReps: session.records[i].isReps,
                                    perSide: session.records[i].perSide,
                                  ),
                                  style: numeralStyle(20, color: p.matrasTeks),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final sessions = state.sessions;
    final streak = computeStreak(sessions, state.now, plan: state.plan);
    final balanceEntries = computeCategoryBalance(
      sessions,
      state.now,
      days: _balanceDays,
    );
    final monthly = monthlyTotals(sessions, state.now, months: 6);
    final bestPrs = computeBestPrs(sessions);
    final animDuration =
        MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progres'),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => _openSettings(context),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('Pengaturan'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Hero Streak Card
            _StreakCard(
              streak: streak,
              weekDays: state.thisWeekDaily,
              todayIndex: state.now.weekday - 1,
            ),
            const SizedBox(height: 28),

            // 2. Tren Aktivitas (switcher Mingguan/Bulanan sejajar header)
            WorkinSectionHeader(
              title:
                  _trendPeriod == _TrendPeriod.weekly
                      ? 'Minggu ini'
                      : '6 bulan terakhir',
              trailing: WorkinPillSwitcher<_TrendPeriod>(
                compact: true,
                options: const [
                  WorkinPillOption(
                    value: _TrendPeriod.weekly,
                    label: 'Mingguan',
                  ),
                  WorkinPillOption(
                    value: _TrendPeriod.monthly,
                    label: 'Bulanan',
                  ),
                ],
                selected: _trendPeriod,
                onSelected: (v) => setState(() => _trendPeriod = v),
              ),
            ),
            const SizedBox(height: 12),
            WorkinCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WorkinPillSwitcher<ActivityMetric>(
                    options: const [
                      WorkinPillOption(
                        value: ActivityMetric.sessions,
                        label: 'Sesi',
                      ),
                      WorkinPillOption(
                        value: ActivityMetric.minutes,
                        label: 'Menit',
                      ),
                      WorkinPillOption(
                        value: ActivityMetric.calories,
                        label: 'Kalori',
                      ),
                    ],
                    selected: _trendMetric,
                    onSelected: (v) => setState(() => _trendMetric = v),
                  ),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: animDuration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    child:
                        _trendPeriod == _TrendPeriod.weekly
                            ? _WeeklyTrendBody(
                              key: ValueKey('weekly-${_trendMetric.name}'),
                              state: state,
                              metric: _trendMetric,
                            )
                            : _MonthlyTrendBody(
                              key: ValueKey('monthly-${_trendMetric.name}'),
                              months: monthly,
                              metric: _trendMetric,
                            ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // 3. Keseimbangan Otot (switcher 7 hari / 30 hari sejajar judul)
            WorkinSectionHeader(
              title: 'Keseimbangan otot',
              trailing: WorkinPillSwitcher<int>(
                compact: true,
                options: const [
                  WorkinPillOption(value: 7, label: '7 hari'),
                  WorkinPillOption(value: 30, label: '30 hari'),
                ],
                selected: _balanceDays,
                onSelected: (v) => setState(() => _balanceDays = v),
              ),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: animDuration,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              child: _CategoryBalanceCard(
                key: ValueKey('balance-$_balanceDays'),
                entries: balanceEntries,
                days: _balanceDays,
              ),
            ),
            const SizedBox(height: 28),

            // 4. Rekor Terbaik (PR) & Tangga Progresi
            const WorkinSectionHeader(title: 'Rekor terbaik'),
            const SizedBox(height: 12),
            _PersonalRecordsCard(
              prs: bestPrs,
              expanded: _showAllPrs,
              onToggleExpanded:
                  () => setState(() => _showAllPrs = !_showAllPrs),
            ),
            const SizedBox(height: 28),

            // 5. Berat Badan
            const WeightSection(),
            const SizedBox(height: 28),

            // 6. Riwayat Sesi
            WorkinSectionHeader(
              title: 'Riwayat',
              subtitle:
                  sessions.isEmpty
                      ? null
                      : 'Ketuk untuk detail · geser kiri untuk menghapus',
            ),
            const SizedBox(height: 12),
            if (sessions.isEmpty)
              const WorkinCard(
                padding: EdgeInsets.zero,
                child: WorkinEmptyState(
                  icon: Icons.history_rounded,
                  title: 'Belum ada riwayat latihan',
                  description:
                      'Selesaikan satu sesi dan seluruh catatannya akan muncul di sini.',
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                ),
              )
            else
              WorkinCard(
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Column(
                    children: [
                      for (var i = 0; i < sessions.length; i++) ...[
                        if (i > 0) const Divider(),
                        _SessionRow(
                          session: sessions[i],
                          onTap:
                              () => _showSessionDetail(
                                context,
                                sessions[i],
                                sessions,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Hero Streak Card bergradasi matras dengan ikon api vektor & strip 7 hari.
class _StreakCard extends StatelessWidget {
  const _StreakCard({
    required this.streak,
    required this.weekDays,
    required this.todayIndex,
  });

  final StreakSummary streak;
  final List<ActivityTotal> weekDays;
  final int todayIndex;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final onHeroSoft = p.onMatras.withValues(alpha: 0.78);

    final statusNote =
        streak.currentStreak == 0
            ? 'Mulai satu sesi untuk membangun streak'
            : streak.activeToday
            ? 'Aktif hari ini'
            : 'Latihan hari ini agar berlanjut';

    final ruleNote =
        streak.scheduleBased
            ? 'Mengikuti jadwal aktif — hari istirahat tidak memutus streak.'
            : 'Menghitung hari latihan beruntun tanpa jeda.';

    return WorkinCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(20),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [p.matras, p.matrasDeep],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: ikon api vektor + label + status pill
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  size: 18,
                  color: streak.currentStreak > 0 ? p.kunyit : onHeroSoft,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Streak saat ini',
                  style: textTheme.titleSmall?.copyWith(color: p.onMatras),
                ),
              ),
              if (streak.activeToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.kunyit.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: p.kunyit.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: p.kunyit,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        statusNote,
                        style: textTheme.labelSmall?.copyWith(
                          color: p.onMatras,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Angka streak besar + perbandingan Terbaik
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: '${streak.currentStreak}',
                        style: numeralStyle(56, color: p.onMatras),
                        children: [
                          TextSpan(
                            text: ' hari',
                            style: numeralStyle(
                              22,
                              color: onHeroSoft,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    if (!streak.activeToday) ...[
                      const SizedBox(height: 4),
                      Text(
                        statusNote,
                        style: textTheme.bodySmall?.copyWith(color: onHeroSoft),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.emoji_events_rounded,
                          size: 13,
                          color: p.kunyit,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Terbaik',
                          style: textTheme.labelSmall?.copyWith(
                            color: onHeroSoft,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        text: '${streak.bestStreak}',
                        style: numeralStyle(28, color: p.onMatras),
                        children: [
                          TextSpan(
                            text: ' hari',
                            style: numeralStyle(
                              14,
                              color: onHeroSoft,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Strip 7 hari (Sen–Min)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _WeekStreakDot(
                      label: dayShortNames[i],
                      active:
                          i < weekDays.length && weekDays[i].sessions > 0,
                      isToday: i == todayIndex,
                      accent: p.kunyit,
                      onAccent: p.onKunyit,
                      onHero: p.onMatras,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            ruleNote,
            style: textTheme.bodySmall?.copyWith(
              color: p.onMatras.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekStreakDot extends StatelessWidget {
  const _WeekStreakDot({
    required this.label,
    required this.active,
    required this.isToday,
    required this.accent,
    required this.onAccent,
    required this.onHero,
  });

  final String label;
  final bool active;
  final bool isToday;
  final Color accent;
  final Color onAccent;
  final Color onHero;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color:
                active
                    ? accent
                    : Colors.white.withValues(alpha: isToday ? 0.16 : 0.10),
            shape: BoxShape.circle,
            border:
                isToday && !active
                    ? Border.all(color: accent, width: 1.75)
                    : null,
          ),
          child: Center(
            child:
                active
                    ? Icon(Icons.check_rounded, size: 15, color: onAccent)
                    : isToday
                    ? Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    )
                    : null,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 10.5,
            fontWeight: isToday || active ? FontWeight.w800 : FontWeight.w600,
            color: isToday || active ? onHero : onHero.withValues(alpha: 0.62),
          ),
        ),
      ],
    );
  }
}

class _WeeklyTrendBody extends StatelessWidget {
  const _WeeklyTrendBody({
    super.key,
    required this.state,
    required this.metric,
  });

  final AppState state;
  final ActivityMetric metric;

  String _compareText(ActivityTotal current, ActivityTotal previous) {
    final cur = metric.valueOf(current);
    final prev = metric.valueOf(previous);
    if (prev == 0) {
      return cur == 0
          ? 'Belum ada aktivitas minggu ini maupun minggu lalu.'
          : 'Minggu lalu belum ada latihan. Awal yang baik.';
    }
    final diff = ((cur - prev) / prev * 100).round();
    if (diff == 0) return 'Sama dengan minggu lalu.';
    if (diff > 0) {
      return '$diff% lebih tinggi dari minggu lalu '
          '(${metric.formatValue(previous)} ${metric.unit}).';
    }
    final gap = (prev - cur).round();
    return 'Kurang ${formatNumber(gap)} ${metric.unit} lagi untuk menyamai minggu lalu.';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final week = state.thisWeek;
    final lastWeek = state.lastWeek;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TargetMeter(
          activeDays: state.activeDaysThisWeek,
          target: state.weeklyTargetDays,
        ),
        const SizedBox(height: 16),
        WeeklyBarChart(
          days: state.thisWeekDaily,
          todayIndex: state.now.weekday - 1,
          height: 112,
          showValues: true,
          metric: metric,
        ),
        const SizedBox(height: 12),
        Text(_compareText(week, lastWeek), style: textTheme.bodySmall),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Metric(
                value: formatNumber(week.calories),
                label: 'kkal',
              ),
            ),
            Expanded(child: Metric(value: '${week.minutes}', label: 'menit')),
            Expanded(child: Metric(value: '${week.sessions}', label: 'sesi')),
          ],
        ),
      ],
    );
  }
}

class _MonthlyTrendBody extends StatelessWidget {
  const _MonthlyTrendBody({
    super.key,
    required this.months,
    required this.metric,
  });

  final List<MonthlyTotal> months;
  final ActivityMetric metric;

  String _compareText(ActivityTotal current, ActivityTotal previous) {
    final cur = metric.valueOf(current);
    final prev = metric.valueOf(previous);
    if (prev == 0) {
      return cur == 0
          ? 'Belum ada aktivitas pada 2 bulan terakhir.'
          : 'Bulan lalu belum ada latihan. Terus jaga ritme bulan ini.';
    }
    final diff = ((cur - prev) / prev * 100).round();
    if (diff == 0) return 'Sama dengan bulan lalu.';
    if (diff > 0) {
      return '$diff% lebih tinggi dari bulan lalu '
          '(${metric.formatValue(previous)} ${metric.unit}).';
    }
    final gap = (prev - cur).round();
    return 'Kurang ${formatNumber(gap)} ${metric.unit} lagi untuk menyamai bulan lalu.';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final currentMonth = months.last;
    final previousMonth =
        months.length >= 2 ? months[months.length - 2] : null;
    final totalCalories = months.fold<double>(
      0,
      (sum, m) => sum + m.total.calories,
    );
    final totalSeconds = months.fold<int>(0, (sum, m) => sum + m.total.seconds);
    final totalSessions = months.fold<int>(
      0,
      (sum, m) => sum + m.total.sessions,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Total 6 bulan: $totalSessions sesi · ${(totalSeconds / 60).round()} mnt · ${formatNumber(totalCalories)} kkal',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        ActivityBarChart(
          height: 112,
          showValues: true,
          items: [
            for (var i = 0; i < months.length; i++)
              ActivityBarItem(
                label: formatShortMonth(months[i].month),
                value: metric.valueOf(months[i].total),
                valueText: metric.formatValue(months[i].total),
                highlighted: i == months.length - 1,
                semanticLabel:
                    '${formatShortMonthYear(months[i].year, months[i].month)}: '
                    '${metric.formatValue(months[i].total)} ${metric.unit}',
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (previousMonth != null)
          Text(
            _compareText(currentMonth.total, previousMonth.total),
            style: textTheme.bodySmall,
          ),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 14),
        Text(
          'Bulan ${formatShortMonthYear(currentMonth.year, currentMonth.month)}',
          style: textTheme.titleSmall,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Metric(
                value: formatNumber(currentMonth.total.calories),
                label: 'kkal',
              ),
            ),
            Expanded(
              child: Metric(
                value: '${currentMonth.total.minutes}',
                label: 'menit',
              ),
            ),
            Expanded(
              child: Metric(
                value: '${currentMonth.total.sessions}',
                label: 'sesi',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Distribusi kategori otot: tampilkan kategori aktif sebagai bar beranimasi,
/// lalu rangkum kategori 0 sesi dalam 1 baris callout ringkas.
class _CategoryBalanceCard extends StatelessWidget {
  const _CategoryBalanceCard({
    super.key,
    required this.entries,
    required this.days,
  });

  final List<CategoryBalanceEntry> entries;
  final int days;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final totalSessions = entries.fold<int>(0, (sum, e) => sum + e.sessions);

    if (totalSessions == 0) {
      return WorkinCard(
        padding: EdgeInsets.zero,
        child: WorkinEmptyState(
          icon: Icons.donut_large_rounded,
          title: 'Belum ada data keseimbangan',
          description:
              'Belum ada sesi dalam $days hari terakhir. Selesaikan latihan untuk '
              'melihat keseimbangan kategori ototmu.',
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        ),
      );
    }

    final trained = [
      for (final e in entries)
        if (e.sessions > 0) e,
    ]..sort((a, b) {
      final bySessions = b.sessions.compareTo(a.sessions);
      if (bySessions != 0) return bySessions;
      final bySeconds = b.seconds.compareTo(a.seconds);
      if (bySeconds != 0) return bySeconds;
      return a.focus.index.compareTo(b.focus.index);
    });

    final untrained = [
      for (final e in entries)
        if (e.sessions == 0) e.focus.label,
    ];

    final totalMinutes = entries.fold<int>(0, (sum, e) => sum + e.seconds);
    final maxShare = trained.first.share;

    return WorkinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$totalSessions sesi · ${(totalMinutes / 60).round()} mnt dalam $days hari terakhir',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < trained.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _CategoryBalanceRow(entry: trained[i], maxShare: maxShare),
          ],
          if (untrained.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.permukaanTinggi,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: p.tintaPudar,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Belum terlatih: ${untrained.join(', ')}',
                      style: textTheme.bodySmall?.copyWith(color: p.tintaPudar),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryBalanceRow extends StatelessWidget {
  const _CategoryBalanceRow({required this.entry, required this.maxShare});

  final CategoryBalanceEntry entry;
  final double maxShare;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final focusColor = p.focusColor(entry.focus);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final barFill =
        entry.sessions == 0 || maxShare == 0
            ? 0.0
            : (entry.share / maxShare).clamp(0.08, 1.0);

    final statText =
        '${entry.sessions} sesi · ${entry.minutes} mnt (${entry.percent}%)';

    return Semantics(
      label: '${entry.focus.label}: $statText',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: focusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.focus.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(color: p.tinta),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(statText, style: textTheme.bodySmall),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Container(
                height: 8,
                color: p.permukaanTinggi,
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: barFill),
                  duration:
                      reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder:
                      (_, value, __) => FractionallySizedBox(
                        widthFactor: value,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: focusColor,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu Rekor Terbaik (PR) gerakan utama beserta visual progress dots tangga progresi.
class _PersonalRecordsCard extends StatelessWidget {
  const _PersonalRecordsCard({
    required this.prs,
    required this.expanded,
    required this.onToggleExpanded,
  });

  final Map<String, ExercisePr> prs;
  final bool expanded;
  final VoidCallback onToggleExpanded;

  static const _collapsedLimit = 6;

  @override
  Widget build(BuildContext context) {
    if (prs.isEmpty) {
      return const WorkinCard(
        padding: EdgeInsets.zero,
        child: WorkinEmptyState(
          icon: Icons.emoji_events_outlined,
          title: 'Belum ada rekor gerakan',
          description:
              'Selesaikan latihan untuk mencatat rekor repetisi, durasi, dan posisi tangga progresimu.',
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        ),
      );
    }

    // Prioritaskan gerakan bertangga progresi, lalu urutkan berdasarkan tanggal terbaru.
    final list = prs.values.toList()..sort((a, b) {
      final aHasLadder = progressionPositionFor(a.exerciseId)?.hasLadder ?? false;
      final bHasLadder = progressionPositionFor(b.exerciseId)?.hasLadder ?? false;
      if (aHasLadder != bHasLadder) return aHasLadder ? -1 : 1;
      return b.achievedAt.compareTo(a.achievedAt);
    });

    final visible =
        expanded || list.length <= _collapsedLimit
            ? list
            : list.take(_collapsedLimit).toList();

    return WorkinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),
            ],
            _PrRow(pr: visible[i]),
          ],
          if (list.length > _collapsedLimit) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                onPressed: onToggleExpanded,
                child: Text(
                  expanded
                      ? 'Tampilkan lebih ringkas'
                      : 'Tampilkan semua rekor (${list.length})',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrRow extends StatelessWidget {
  const _PrRow({required this.pr});

  final ExercisePr pr;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final position = progressionPositionFor(pr.exerciseId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: p.kunyit.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.emoji_events_rounded, size: 14, color: p.kunyit),
                  const SizedBox(width: 4),
                  Text(
                    'PR',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: p.tinta,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pr.exerciseName, style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Tercapai ${formatShortDate(pr.achievedAt)}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              pr.formattedValue,
              style: numeralStyle(26, color: p.matrasTeks),
            ),
          ],
        ),
        if (position != null && position.hasLadder) ...[
          const SizedBox(height: 12),
          // Visual progress dots untuk posisi tangga progresi.
          Row(
            children: [
              for (var step = 0; step < position.totalSteps; step++) ...[
                if (step > 0)
                  Expanded(
                    child: Container(
                      height: 2.5,
                      color:
                          step <= position.currentIndex
                              ? p.matrasTeks
                              : p.garis,
                    ),
                  ),
                Container(
                  width: step == position.currentIndex ? 12 : 8,
                  height: step == position.currentIndex ? 12 : 8,
                  decoration: BoxDecoration(
                    color:
                        step == position.currentIndex
                            ? p.kunyit
                            : step < position.currentIndex
                            ? p.matrasTeks
                            : p.permukaanTinggi,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          step == position.currentIndex
                              ? p.matrasTeks
                              : step < position.currentIndex
                              ? p.matrasTeks
                              : p.garis,
                      width: step == position.currentIndex ? 2 : 1.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(_ladderLabel(position), style: textTheme.bodySmall),
        ],
      ],
    );
  }

  String _ladderLabel(ProgressionPosition position) {
    final stepInfo = 'Tangga ${position.stepNumber}/${position.totalSteps}';
    if (position.harder != null) {
      return '$stepInfo · Berikutnya: ${position.harder!.name}';
    }
    return '$stepInfo · Variasi tertinggi';
  }
}

/// Satu kotak per hari target; terisi untuk hari yang sudah latihan.
class _TargetMeter extends StatelessWidget {
  const _TargetMeter({required this.activeDays, required this.target});

  final int activeDays;
  final int target;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reached = activeDays >= target;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: '$activeDays dari $target hari target',
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < target; i++)
              Container(
                width: 18,
                height: 18,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: i < activeDays ? p.matrasTeks : p.permukaanTinggi,
                  border: Border.all(
                    color: i < activeDays ? p.matrasTeks : p.garis,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(5),
                ),
                child:
                    i < activeDays
                        ? Icon(Icons.check_rounded, size: 12, color: p.onMatras)
                        : null,
              ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                reached
                    ? 'Target $target hari tercapai'
                    : '$activeDays dari $target hari target',
                style: textTheme.titleSmall?.copyWith(
                  color: reached ? p.matrasTeks : p.tintaPudar,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, required this.onTap});

  final WorkoutSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final focus =
        session.focus ??
        programById(session.programId)?.focus ??
        BodyFocus.fullBody;
    final focusColor = p.focusColor(focus);

    return Dismissible(
      key: ValueKey(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: p.bahaya,
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss:
          (_) => showDialog<bool>(
            context: context,
            builder:
                (context) => AlertDialog(
                  title: const Text('Hapus sesi ini?'),
                  content: Text(
                    '${session.programName}, ${formatDateTime(session.startedAt)}',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Batal'),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: p.bahaya),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Hapus sesi'),
                    ),
                  ],
                ),
          ),
      onDismissed: (_) => AppScope.read(context).deleteSession(session.id),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: focusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: focusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.programName,
                        style: textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${focus.label} · ${formatDateTime(session.startedAt)}',
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: formatNumber(session.calories),
                        style: numeralStyle(23, color: p.tinta),
                        children: [
                          TextSpan(
                            text: ' kkal',
                            style: numeralStyle(
                              12.5,
                              color: p.tintaPudar,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatClock(session.durationSeconds),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: p.tintaPudar.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
