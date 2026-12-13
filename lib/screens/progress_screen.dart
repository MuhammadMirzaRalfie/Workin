import 'package:flutter/material.dart';

import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../models/workout_session.dart';
import '../services/pr_tracker.dart';
import '../services/stats.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/metric.dart';
import '../widgets/profile_form.dart';
import '../widgets/settings_sections.dart';
import '../widgets/weekly_bar_chart.dart';
import '../widgets/weight_section.dart';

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

  void _openProfile(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (sheetContext) => SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                24,
                20,
                24 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Pengaturan',
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 20),
                  const _ThemePicker(),
                  const SizedBox(height: 24),
                  const VoiceSetting(),
                  const SizedBox(height: 20),
                  const ReminderSetting(),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 20),
                  const BackupSetting(),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 20),
                  ProfileForm(
                    submitLabel: 'Simpan',
                    onSaved: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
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
            onPressed: () => _openProfile(context),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('Pengaturan'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Kartu Streak
            _StreakCard(streak: streak),
            const SizedBox(height: 24),

            // 2. Tren Mingguan / Bulanan
            Text(
              _trendPeriod == _TrendPeriod.weekly
                  ? 'Minggu ini'
                  : '6 bulan terakhir',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            SegmentedButton<_TrendPeriod>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: _TrendPeriod.weekly,
                  label: Text('Mingguan'),
                ),
                ButtonSegment(
                  value: _TrendPeriod.monthly,
                  label: Text('Bulanan'),
                ),
              ],
              selected: {_trendPeriod},
              onSelectionChanged:
                  (selected) => setState(() => _trendPeriod = selected.first),
            ),
            const SizedBox(height: 12),
            SegmentedButton<ActivityMetric>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ActivityMetric.sessions,
                  label: Text('Sesi'),
                ),
                ButtonSegment(
                  value: ActivityMetric.minutes,
                  label: Text('Menit'),
                ),
                ButtonSegment(
                  value: ActivityMetric.calories,
                  label: Text('Kalori'),
                ),
              ],
              selected: {_trendMetric},
              onSelectionChanged:
                  (selected) => setState(() => _trendMetric = selected.first),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: animDuration,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              child:
                  _trendPeriod == _TrendPeriod.weekly
                      ? _WeeklyTrendCard(
                        key: ValueKey('weekly-${_trendMetric.name}'),
                        state: state,
                        metric: _trendMetric,
                      )
                      : _MonthlyTrendCard(
                        key: ValueKey('monthly-${_trendMetric.name}'),
                        months: monthly,
                        metric: _trendMetric,
                      ),
            ),
            const SizedBox(height: 24),

            // 3. Keseimbangan Kategori Otot (7 / 30 hari)
            Text('Keseimbangan otot', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 7, label: Text('7 hari')),
                ButtonSegment(value: 30, label: Text('30 hari')),
              ],
              selected: {_balanceDays},
              onSelectionChanged:
                  (selected) => setState(() => _balanceDays = selected.first),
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
            const SizedBox(height: 24),

            // 4. Rekor Terbaik (PR) & Tangga Progresi
            Text('Rekor terbaik', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            _PersonalRecordsCard(
              prs: bestPrs,
              expanded: _showAllPrs,
              onToggleExpanded:
                  () => setState(() => _showAllPrs = !_showAllPrs),
            ),
            const SizedBox(height: 24),

            // 5. Berat Badan
            const WeightSection(),
            const SizedBox(height: 24),

            // 6. Riwayat Sesi
            Text('Riwayat', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            if (sessions.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.permukaan,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.garis),
                ),
                child: Text(
                  'Belum ada latihan. Selesaikan satu sesi dan catatannya '
                  'muncul di sini.',
                  style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
                ),
              )
            else ...[
              Text('Geser ke kiri untuk menghapus', style: textTheme.bodySmall),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: p.permukaan,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.garis),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < sessions.length; i++) ...[
                      if (i > 0) const Divider(),
                      _SessionRow(session: sessions[i]),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kartu Streak saat ini & terbaik (angka tabular BarlowCondensed, tanpa hiasan berlebih).
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});

  final StreakSummary streak;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.permukaan,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Streak saat ini', style: textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Text.rich(
                        TextSpan(
                          text: '${streak.currentStreak}',
                          style: numeralStyle(
                            44,
                            color:
                                streak.currentStreak > 0
                                    ? p.matrasTeks
                                    : p.tinta,
                          ),
                          children: [
                            TextSpan(
                              text: ' hari',
                              style: numeralStyle(
                                18,
                                color: p.tintaPudar,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(statusNote, style: textTheme.bodySmall),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: VerticalDivider(width: 1, thickness: 1, color: p.garis),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Terbaik', style: textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Text.rich(
                        TextSpan(
                          text: '${streak.bestStreak}',
                          style: numeralStyle(44, color: p.tinta),
                          children: [
                            TextSpan(
                              text: ' hari',
                              style: numeralStyle(
                                18,
                                color: p.tintaPudar,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        streak.bestStreak > 0
                            ? 'Rekor sepanjang waktu'
                            : 'Belum ada rekor',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),
          Text(ruleNote, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _WeeklyTrendCard extends StatelessWidget {
  const _WeeklyTrendCard({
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
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final week = state.thisWeek;
    final lastWeek = state.lastWeek;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.permukaan,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.garis),
      ),
      child: Column(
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
          const SizedBox(height: 16),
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
      ),
    );
  }
}

class _MonthlyTrendCard extends StatelessWidget {
  const _MonthlyTrendCard({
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
    final p = context.palette;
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.permukaan,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.garis),
      ),
      child: Column(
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
          const SizedBox(height: 16),
          Text(
            'Bulan ${formatShortMonthYear(currentMonth.year, currentMonth.month)}',
            style: textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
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
      ),
    );
  }
}

/// Distribusi 8 kategori otot dengan batang horizontal berwarna fokus anti-slop.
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
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.permukaan,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.garis),
        ),
        child: Text(
          'Belum ada sesi dalam $days hari terakhir. Selesaikan latihan untuk '
          'melihat keseimbangan kategori ototmu.',
          style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
        ),
      );
    }

    // Urutkan kategori dengan sesi terbanyak di atas agar pola latihan langsung terbaca.
    final sorted = [...entries]..sort((a, b) {
      final bySessions = b.sessions.compareTo(a.sessions);
      if (bySessions != 0) return bySessions;
      final bySeconds = b.seconds.compareTo(a.seconds);
      if (bySeconds != 0) return bySeconds;
      return a.focus.index.compareTo(b.focus.index);
    });

    final totalMinutes = entries.fold<int>(0, (sum, e) => sum + e.seconds);
    final maxShare = sorted.first.share;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.permukaan,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$totalSessions sesi · ${(totalMinutes / 60).round()} mnt dalam $days hari terakhir',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < sorted.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _CategoryBalanceRow(
              entry: sorted[i],
              maxShare: maxShare,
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
    final barFill =
        entry.sessions == 0 || maxShare == 0
            ? 0.0
            : (entry.share / maxShare).clamp(0.06, 1.0);

    final statText =
        entry.sessions == 0
            ? '0 sesi'
            : '${entry.sessions} sesi · ${entry.minutes} mnt (${entry.percent}%)';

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
                    color: entry.sessions > 0 ? focusColor : p.garis,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.focus.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: entry.sessions > 0 ? p.tinta : p.tintaPudar,
                    ),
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
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                height: 8,
                color: p.garis,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: barFill,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: focusColor,
                      borderRadius: BorderRadius.circular(4),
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

/// Kartu Rekor Terbaik (PR) gerakan utama beserta posisi tangga progresi.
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
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    if (prs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.permukaan,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.garis),
        ),
        child: Text(
          'Belum ada rekor gerakan. Selesaikan latihan untuk mencatat rekor '
          'repetisi, durasi, dan posisi tangga progresimu.',
          style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.permukaan,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
          const SizedBox(height: 8),
          Row(
            children: [
              for (var step = 0; step < position.totalSteps; step++) ...[
                if (step > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color:
                          step <= position.currentIndex
                              ? p.matrasTeks
                              : p.garis,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _ladderLabel(position),
            style: textTheme.bodySmall,
          ),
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

/// Pilihan tema; langsung diterapkan tanpa menekan Simpan.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tampilan', style: textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Mode gelap lebih nyaman untuk latihan malam di ruangan redup.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('Ikuti sistem')),
            ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
          ],
          selected: {state.themeMode},
          onSelectionChanged: (s) => state.setThemeMode(s.first),
        ),
      ],
    );
  }
}

/// Satu kotak per hari target; terisi untuk hari yang sudah latihan.
class _TargetMeter extends StatelessWidget {
  const _TargetMeter({required this.activeDays, required this.target});

  final int activeDays;
  final int target;

  @override
  Widget build(BuildContext context) {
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
                  color: i < activeDays ? context.palette.matrasTeks : null,
                  border: Border.all(
                    color:
                        i < activeDays
                            ? context.palette.matrasTeks
                            : context.palette.garis,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                reached
                    ? 'Target $target hari tercapai'
                    : '$activeDays dari $target hari target',
                style: textTheme.titleSmall?.copyWith(
                  color:
                      reached
                          ? context.palette.matrasTeks
                          : context.palette.tintaPudar,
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
  const _SessionRow({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final focus =
        session.focus ??
        programById(session.programId)?.focus ??
        BodyFocus.fullBody;

    return Dismissible(
      key: ValueKey(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Theme.of(context).colorScheme.error,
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
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Hapus sesi'),
                    ),
                  ],
                ),
          ),
      onDismissed: (_) => AppScope.read(context).deleteSession(session.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: p.focusColor(focus),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(session.programName, style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    '${focus.label} · ${formatDateTime(session.startedAt)}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text.rich(
                  TextSpan(
                    text: formatNumber(session.calories),
                    style: numeralStyle(24),
                    children: [
                      TextSpan(
                        text: ' kkal',
                        style: numeralStyle(
                          13,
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
          ],
        ),
      ),
    );
  }
}
