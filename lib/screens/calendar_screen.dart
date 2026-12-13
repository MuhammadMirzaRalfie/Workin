import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../models/workout_session.dart';
import '../services/calendar_export.dart';
import '../services/plan_builder.dart';
import '../services/pr_tracker.dart';
import '../services/stats.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'plan_screen.dart';
import 'program_detail_screen.dart';
import 'workout_player_screen.dart';

/// Tab Kalender: grid bulanan riwayat + jadwal split, detail tanggal, & ekspor HP.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    this.exporter = const MethodChannelCalendarExporter(),
  });

  final CalendarExporter exporter;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final today = startOfDay(AppScope.of(context).now);
    _visibleMonth = DateTime(today.year, today.month, 1);
    _selectedDate = today;
    _initialized = true;
  }

  void _changeMonth(int delta, DateTime today) {
    final nextMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + delta,
      1,
    );
    final isTodayMonth =
        nextMonth.year == today.year && nextMonth.month == today.month;
    setState(() {
      _visibleMonth = nextMonth;
      _selectedDate = isTodayMonth ? today : nextMonth;
    });
  }

  void _jumpToToday(DateTime today) {
    setState(() {
      _visibleMonth = DateTime(today.year, today.month, 1);
      _selectedDate = today;
    });
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = startOfDay(date);
    });
  }

  Future<void> _exportSingleSession({
    required WorkoutProgram program,
    required DateTime date,
    required AppState state,
    int? weekNumber,
  }) async {
    final event = buildSingleSessionEvent(
      program: program,
      date: date,
      hour: state.reminder.hour,
      minute: state.reminder.minute,
      weekNumber: weekNumber,
    );
    final openedNative = await widget.exporter.insertToDeviceCalendar(event);
    if (!mounted) return;
    if (openedNative) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Membuka aplikasi kalender di HP')),
      );
      return;
    }
    final ics = generateIcs([event], generatedAt: state.now);
    await _showIcsExportSheet(
      title: 'Ekspor ke kalender',
      subtitle:
          '${program.name} · ${formatDayDate(date)}, pukul '
          '${formatTime(state.reminder.hour, state.reminder.minute)}',
      events: [event],
      icsContent: ics,
      fileName: 'workin-${planDateKey(date)}.ics',
      subject: event.summary,
    );
  }

  Future<void> _exportFourWeekPlan(AppState state, TrainingPlan plan) async {
    final events = buildPlanExportEvents(
      plan: plan,
      hour: state.reminder.hour,
      minute: state.reminder.minute,
    );
    if (events.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada sesi terjadwal untuk diekspor')),
      );
      return;
    }
    final ics = generateIcs(events, generatedAt: state.now);
    await _showIcsExportSheet(
      title: 'Ekspor jadwal 4 minggu',
      subtitle:
          '${events.length} sesi terjadwal · pukul '
          '${formatTime(state.reminder.hour, state.reminder.minute)}',
      events: events,
      icsContent: ics,
      fileName: 'workin-jadwal-4-minggu.ics',
      subject: 'Jadwal 4 Minggu Workin (${plan.splitStyle.label})',
    );
  }

  Future<void> _showIcsExportSheet({
    required String title,
    required String subtitle,
    required List<CalendarExportEvent> events,
    required String icsContent,
    required String fileName,
    required String subject,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final p = sheetContext.palette;
        final textTheme = Theme.of(sheetContext).textTheme;
        final preview = events.take(3).toList();
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(subtitle, style: textTheme.bodySmall),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: p.permukaan,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.garis),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < preview.length; i++) ...[
                        if (i > 0) ...[
                          const SizedBox(height: 8),
                          const Divider(),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    preview[i].summary.replaceFirst(
                                      'Workin: ',
                                      '',
                                    ),
                                    style: textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${formatDayDate(preview[i].start)}, '
                                    '${formatTime(preview[i].start.hour, preview[i].start.minute)}',
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${preview[i].duration.inMinutes} mnt',
                              style: textTheme.labelMedium?.copyWith(
                                color: p.matrasTeks,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (events.length > preview.length) ...[
                        const SizedBox(height: 8),
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          '+${events.length - preview.length} sesi lainnya dalam format .ics (RFC 5545)',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () async {
                    final shared = await widget.exporter.shareIcsContent(
                      icsContent: icsContent,
                      fileName: fileName,
                      subject: subject,
                    );
                    if (!sheetContext.mounted) return;
                    if (!shared) {
                      await Clipboard.setData(ClipboardData(text: icsContent));
                      if (!sheetContext.mounted) return;
                      Navigator.of(sheetContext).pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Format .ics disalin ke papan klip'),
                        ),
                      );
                      return;
                    }
                    Navigator.of(sheetContext).pop();
                  },
                  icon: const Icon(Icons.ios_share_rounded),
                  label: const Text('Bagikan jadwal .ics'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: icsContent));
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Format .ics disalin ke papan klip'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Salin teks .ics'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  BodyFocus _focusForSession(WorkoutSession session) {
    return session.focus ??
        programById(session.programId)?.focus ??
        BodyFocus.fullBody;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final today = startOfDay(state.now);
    final plan = state.plan;
    final planStatus = state.planStatus;
    final hasActivePlan = plan != null && planStatus != null && !planStatus.isFinished;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final monthStart = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final monthEnd = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0);

    // Kelompokkan sesi per tanggal.
    final sessionsByDate = <String, List<WorkoutSession>>{};
    for (final s in state.sessions) {
      final key = planDateKey(s.startedAt);
      (sessionsByDate[key] ??= []).add(s);
    }

    // Jadwal rencana aktif untuk seluruh bulan yang ditampilkan.
    final scheduleByDate = <String, ScheduledDay>{};
    if (plan != null) {
      final monthSchedule = scheduledDaysForRange(
        plan,
        state.sessions,
        monthStart,
        monthEnd,
        now: state.now,
      );
      for (final d in monthSchedule) {
        scheduleByDate[planDateKey(d.date)] = d;
      }
    }

    final selectedKey = planDateKey(_selectedDate);
    final selectedSessions = sessionsByDate[selectedKey] ?? const [];
    final selectedDayPlan =
        plan == null
            ? null
            : scheduleByDate[selectedKey] ??
                dayPlanForDate(
                  plan,
                  state.sessions,
                  _selectedDate,
                  now: state.now,
                );

    final isSelectedToday = selectedKey == planDateKey(today);
    final isSelectedPast = _selectedDate.isBefore(today);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender'),
        actions: [
          if (hasActivePlan)
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => _exportFourWeekPlan(state, plan),
              icon: const Icon(Icons.event_available_outlined, size: 18),
              label: const Text('Ekspor jadwal'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Header navigasi bulan + tombol Hari ini.
          Row(
            children: [
              IconButton(
                tooltip: 'Bulan sebelumnya',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => _changeMonth(-1, today),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  formatMonthYear(_visibleMonth),
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => _changeMonth(1, today),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: () => _jumpToToday(today),
                child: const Text('Hari ini'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Grid bulanan dalam 1 kartu permukaan bersih.
          Container(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
            decoration: BoxDecoration(
              color: p.permukaan,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.garis),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    for (final dayName in dayShortNames)
                      Expanded(
                        child: Center(
                          child: Text(
                            dayName,
                            style: textTheme.labelSmall?.copyWith(
                              color: p.tintaPudar,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _MonthGrid(
                  monthStart: monthStart,
                  daysInMonth: monthEnd.day,
                  today: today,
                  selectedDate: _selectedDate,
                  sessionsByDate: sessionsByDate,
                  scheduleByDate: scheduleByDate,
                  focusForSession: _focusForSession,
                  onSelectDate: _selectDate,
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _LegendItem(
                        marker: _DotMarker(color: p.focusFullBody),
                        label: 'Selesai',
                      ),
                      _LegendItem(
                        marker: Container(
                          width: 12,
                          height: 3,
                          decoration: BoxDecoration(
                            color: p.matrasTeks,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        label: 'Jadwal',
                      ),
                      _LegendItem(
                        marker: _DotMarker(color: p.air.withValues(alpha: 0.6)),
                        label: 'Istirahat',
                      ),
                      _LegendItem(
                        marker: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: p.kunyit.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: p.kunyit, width: 1.5),
                          ),
                        ),
                        label: 'Hari ini',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Header tanggal terpilih.
          Row(
            children: [
              Expanded(
                child: Text(
                  formatDayDate(_selectedDate),
                  style: textTheme.titleLarge,
                ),
              ),
              Text(
                isSelectedToday
                    ? 'Hari ini'
                    : isSelectedPast
                    ? (selectedSessions.isNotEmpty ? 'Selesai' : 'Lalu')
                    : 'Mendatang',
                style: textTheme.labelMedium?.copyWith(
                  color: isSelectedToday ? p.matrasTeks : p.tintaPudar,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Panel detail tanggal terpilih.
          AnimatedSwitcher(
            duration:
                disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            child: _SelectedDatePanel(
              key: ValueKey(
                '$selectedKey-${selectedSessions.length}-${selectedDayPlan?.status}',
              ),
              selectedDate: _selectedDate,
              isToday: isSelectedToday,
              isPast: isSelectedPast,
              state: state,
              sessions: selectedSessions,
              allSessions: state.sessions,
              dayPlan: selectedDayPlan,
              focusForSession: _focusForSession,
              onStartProgram: (program) => startWorkout(context, program),
              onOpenDetail:
                  (program) => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProgramDetailScreen(program: program),
                    ),
                  ),
              onExportSession:
                  (program, weekNumber) => _exportSingleSession(
                    program: program,
                    date: _selectedDate,
                    state: state,
                    weekNumber: weekNumber,
                  ),
              onOpenPlan: () => openPlan(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.monthStart,
    required this.daysInMonth,
    required this.today,
    required this.selectedDate,
    required this.sessionsByDate,
    required this.scheduleByDate,
    required this.focusForSession,
    required this.onSelectDate,
  });

  final DateTime monthStart;
  final int daysInMonth;
  final DateTime today;
  final DateTime selectedDate;
  final Map<String, List<WorkoutSession>> sessionsByDate;
  final Map<String, ScheduledDay> scheduleByDate;
  final BodyFocus Function(WorkoutSession) focusForSession;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final leadingBlanks = monthStart.weekday - DateTime.monday;
    final totalCells = leadingBlanks + daysInMonth;
    final rowCount = (totalCells / 7).ceil();
    final todayKey = planDateKey(today);
    final selectedKey = planDateKey(selectedDate);

    return Column(
      children: [
        for (var row = 0; row < rowCount; row++) ...[
          if (row > 0) const SizedBox(height: 4),
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: _buildCell(
                    context,
                    cellIndex: row * 7 + col,
                    leadingBlanks: leadingBlanks,
                    todayKey: todayKey,
                    selectedKey: selectedKey,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCell(
    BuildContext context, {
    required int cellIndex,
    required int leadingBlanks,
    required String todayKey,
    required String selectedKey,
  }) {
    final dayNumber = cellIndex - leadingBlanks + 1;
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 48);
    }

    final date = DateTime(monthStart.year, monthStart.month, dayNumber);
    final key = planDateKey(date);
    final isToday = key == todayKey;
    final isSelected = key == selectedKey;
    final isPast = date.isBefore(today);
    final daySessions = sessionsByDate[key] ?? const [];
    final dayPlan = scheduleByDate[key];

    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    // Warna titik kategori (maksimal 3 titik jika multi-sesi).
    final completedColors = [
      for (final s in daySessions.take(3)) p.focusColor(focusForSession(s)),
    ];

    final isUpcomingSplit =
        !isPast &&
        daySessions.isEmpty &&
        dayPlan != null &&
        !dayPlan.isOutsidePlan &&
        (dayPlan.status == DayPlanStatus.workout ||
            dayPlan.status == DayPlanStatus.missedCatchUp);
    final isRestDay =
        daySessions.isEmpty &&
        dayPlan != null &&
        !dayPlan.isOutsidePlan &&
        dayPlan.status == DayPlanStatus.restMobility;
    final isMissedPast =
        isPast &&
        daySessions.isEmpty &&
        dayPlan != null &&
        !dayPlan.isOutsidePlan &&
        dayPlan.status == DayPlanStatus.missedCatchUp;

    final Color? bgColor =
        isSelected
            ? p.matras
            : isToday
            ? p.kunyit.withValues(alpha: 0.14)
            : null;

    final Border? border =
        isSelected && isToday
            ? Border.all(color: p.kunyit, width: 2)
            : isToday
            ? Border.all(color: p.kunyit, width: 1.5)
            : null;

    final textColor = isSelected ? p.onMatras : p.tinta;

    final statusNote =
        daySessions.isNotEmpty
            ? '${daySessions.length} sesi selesai'
            : isUpcomingSplit
            ? 'Jadwal latihan'
            : isRestDay
            ? 'Hari istirahat'
            : 'Tidak ada jadwal';

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${formatDayDate(date)}, $statusNote',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: bgColor ?? Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: border?.top ?? BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelectDate(date),
            child: SizedBox(
              height: 48,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$dayNumber',
                    style: textTheme.bodyMedium?.copyWith(
                      color: textColor,
                      fontWeight:
                          isSelected || isToday
                              ? FontWeight.w800
                              : FontWeight.w600,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: 8,
                    child: Center(
                      child:
                          completedColors.isNotEmpty
                              ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var i = 0; i < completedColors.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 2),
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: completedColors[i],
                                        shape: BoxShape.circle,
                                        border:
                                            isSelected
                                                ? Border.all(
                                                  color: p.onMatras.withValues(
                                                    alpha: 0.85,
                                                  ),
                                                  width: 0.8,
                                                )
                                                : null,
                                      ),
                                    ),
                                  ],
                                ],
                              )
                              : isUpcomingSplit
                              ? Container(
                                width: 16,
                                height: 2.5,
                                decoration: BoxDecoration(
                                  color: isSelected ? p.onMatras : p.matrasTeks,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              )
                              : isMissedPast
                              ? Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: p.kunyit,
                                  shape: BoxShape.circle,
                                ),
                              )
                              : isRestDay
                              ? Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color:
                                      isSelected
                                          ? p.onMatras.withValues(alpha: 0.65)
                                          : p.air.withValues(alpha: 0.6),
                                  shape: BoxShape.circle,
                                ),
                              )
                              : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedDatePanel extends StatelessWidget {
  const _SelectedDatePanel({
    super.key,
    required this.selectedDate,
    required this.isToday,
    required this.isPast,
    required this.state,
    required this.sessions,
    required this.allSessions,
    required this.dayPlan,
    required this.focusForSession,
    required this.onStartProgram,
    required this.onOpenDetail,
    required this.onExportSession,
    required this.onOpenPlan,
  });

  final DateTime selectedDate;
  final bool isToday;
  final bool isPast;
  final AppState state;
  final List<WorkoutSession> sessions;
  final List<WorkoutSession> allSessions;
  final ScheduledDay? dayPlan;
  final BodyFocus Function(WorkoutSession) focusForSession;
  final ValueChanged<WorkoutProgram> onStartProgram;
  final ValueChanged<WorkoutProgram> onOpenDetail;
  final void Function(WorkoutProgram program, int? weekNumber) onExportSession;
  final VoidCallback onOpenPlan;

  int _prCountFor(WorkoutSession session) {
    if (session.records.isEmpty) return 0;
    final earlier = [
      for (final other in allSessions)
        if (other.id != session.id && other.startedAt.isBefore(session.startedAt))
          other,
    ];
    return detectNewPrs(session, earlier).length;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final weightKg = state.weightKg ?? 60;

    final children = <Widget>[];

    // 1. Sesi yang sudah selesai pada tanggal terpilih.
    if (sessions.isNotEmpty) {
      children.add(
        Container(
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
                sessions.length == 1
                    ? 'Sesi selesai'
                    : '${sessions.length} sesi selesai',
                style: textTheme.titleSmall?.copyWith(color: p.tintaPudar),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < sessions.length; i++) ...[
                if (i > 0) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                ],
                _CompletedSessionRow(
                  session: sessions[i],
                  focus: focusForSession(sessions[i]),
                  prCount: _prCountFor(sessions[i]),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // 2. Jadwal latihan / mobilitas untuk tanggal hari ini, mendatang, atau terlewat.
    final scheduleWidget = _buildScheduleCard(
      context,
      p: p,
      textTheme: textTheme,
      weightKg: weightKg,
    );
    if (scheduleWidget != null) {
      if (children.isNotEmpty) children.add(const SizedBox(height: 12));
      children.add(scheduleWidget);
    }

    if (children.isEmpty) {
      children.add(
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.permukaan,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.garis),
          ),
          child: Text(
            'Tidak ada catatan latihan pada tanggal ini.',
            style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget? _buildScheduleCard(
    BuildContext context, {
    required AppPalette p,
    required TextTheme textTheme,
    required double weightKg,
  }) {
    final activeDayPlan =
        dayPlan != null && !dayPlan!.isOutsidePlan ? dayPlan : null;

    // Tanggal di dalam rencana 4 minggu aktif.
    if (activeDayPlan != null) {
      switch (activeDayPlan.status) {
        case DayPlanStatus.workout:
        case DayPlanStatus.missedCatchUp:
          final program = activeDayPlan.program;
          if (program == null) return null;
          final isMissedPast = isPast && activeDayPlan.status == DayPlanStatus.missedCatchUp;
          final header =
              isMissedPast
                  ? 'Jadwal terlewat · Minggu ${activeDayPlan.weekNumber} dari 4'
                  : 'Jadwal split · Minggu ${activeDayPlan.weekNumber} dari 4';
          return _ProgramActionCard(
            headerLabel: header,
            program: program,
            weightKg: weightKg,
            accentColor: p.focusColor(program.focus),
            primaryButtonLabel: isMissedPast ? null : 'Mulai latihan',
            secondaryStartLabel: isMissedPast ? 'Kerjakan sekarang' : null,
            showExportButton: !isPast,
            onOpenDetail: () => onOpenDetail(program),
            onStart: () => onStartProgram(program),
            onExport: () => onExportSession(program, activeDayPlan.weekNumber),
          );

        case DayPlanStatus.restMobility:
          final mobility = activeDayPlan.mobilityProgram;
          if (mobility != null && !isPast) {
            return _ProgramActionCard(
              headerLabel:
                  'Hari istirahat · Pemulihan opsional (Minggu ${activeDayPlan.weekNumber})',
              program: mobility,
              weightKg: weightKg,
              accentColor: p.focusColor(BodyFocus.mobility),
              primaryButtonLabel:
                  sessions.isEmpty ? 'Mulai latihan' : null,
              secondaryStartLabel:
                  sessions.isNotEmpty ? 'Mulai mobilitas' : null,
              showExportButton: true,
              onOpenDetail: () => onOpenDetail(mobility),
              onStart: () => onStartProgram(mobility),
              onExport:
                  () => onExportSession(mobility, activeDayPlan.weekNumber),
            );
          }
          if (sessions.isNotEmpty) return null;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.permukaan,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.garis),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _DotMarker(color: p.air),
                    const SizedBox(width: 8),
                    Text('Hari istirahat', style: textTheme.titleSmall),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Istirahat penuh membantu pemulihan otot sebelum sesi berikutnya.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          );

        case DayPlanStatus.completed:
          if (isPast || sessions.isNotEmpty) return null;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.permukaan,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.garis),
            ),
            child: Text(
              'Target jadwal minggu ${activeDayPlan.weekNumber} sudah terpenuhi.',
              style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
            ),
          );
      }
    }

    // Tidak ada rencana aktif (atau di luar 4 minggu): tampilkan saran rotasi harian untuk hari ini/mendatang.
    if (isPast) return null;
    final suggested = state.programForDate(selectedDate);
    return _ProgramActionCard(
      headerLabel: isToday ? 'Saran latihan hari ini' : 'Saran rotasi harian',
      program: suggested,
      weightKg: weightKg,
      accentColor: p.focusColor(suggested.focus),
      primaryButtonLabel: sessions.isEmpty ? 'Mulai latihan' : null,
      secondaryStartLabel: sessions.isNotEmpty ? 'Latihan lagi' : null,
      showExportButton: true,
      footerActionLabel: 'Susun jadwal 4 minggu',
      onFooterAction: onOpenPlan,
      onOpenDetail: () => onOpenDetail(suggested),
      onStart: () => onStartProgram(suggested),
      onExport: () => onExportSession(suggested, null),
    );
  }
}

class _CompletedSessionRow extends StatelessWidget {
  const _CompletedSessionRow({
    required this.session,
    required this.focus,
    required this.prCount,
  });

  final WorkoutSession session;
  final BodyFocus focus;
  final int prCount;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final minutes = math.max(1, (session.durationSeconds / 60).round());
    final details = [
      '$minutes mnt (${formatClock(session.durationSeconds)})',
      '${formatNumber(session.calories)} kkal',
      '${session.exercisesDone} gerakan',
      if (prCount > 0) '$prCount PR baru',
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _DotMarker(color: p.focusColor(focus)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                focus.label,
                style: textTheme.labelMedium?.copyWith(
                  color: p.focusColor(focus),
                ),
              ),
            ),
            Text(
              formatTime(session.startedAt.hour, session.startedAt.minute),
              style: textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(session.programName, style: textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(details, style: textTheme.bodySmall),
      ],
    );
  }
}

class _ProgramActionCard extends StatelessWidget {
  const _ProgramActionCard({
    required this.headerLabel,
    required this.program,
    required this.weightKg,
    required this.accentColor,
    required this.onOpenDetail,
    required this.onStart,
    required this.onExport,
    this.primaryButtonLabel,
    this.secondaryStartLabel,
    this.showExportButton = true,
    this.footerActionLabel,
    this.onFooterAction,
  });

  final String headerLabel;
  final WorkoutProgram program;
  final double weightKg;
  final Color accentColor;
  final String? primaryButtonLabel;
  final String? secondaryStartLabel;
  final bool showExportButton;
  final String? footerActionLabel;
  final VoidCallback? onFooterAction;
  final VoidCallback onOpenDetail;
  final VoidCallback onStart;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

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
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onOpenDetail,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _DotMarker(color: accentColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        headerLabel,
                        style: textTheme.labelMedium?.copyWith(
                          color: accentColor,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: p.tintaPudar,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(program.name, style: textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  '${program.totalMinutes} mnt · '
                  '${formatNumber(program.estimateCalories(weightKg))} kkal · '
                  '${program.focus.label} · ${program.level.label}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (primaryButtonLabel != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(primaryButtonLabel!),
            ),
          ] else if (secondaryStartLabel != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(secondaryStartLabel!),
            ),
          ],
          if (showExportButton) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onExport,
              icon: const Icon(Icons.event_outlined),
              label: const Text('Ekspor ke kalender'),
            ),
          ],
          if (footerActionLabel != null && onFooterAction != null) ...[
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onFooterAction,
                child: Text(footerActionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DotMarker extends StatelessWidget {
  const _DotMarker({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.marker, required this.label});

  final Widget marker;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        marker,
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
