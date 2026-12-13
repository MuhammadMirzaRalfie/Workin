import 'dart:math' as math;

import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../models/workout_session.dart';
import 'stats.dart';

/// Jumlah sesi per minggu dari target mingguan: minimal 2 (WHO/ACSM untuk
/// latihan kekuatan), maksimal 6 supaya tetap ada hari istirahat.
int planSessionsFor(int weeklyTargetDays) => weeklyTargetDays.clamp(
  TrainingPlan.minTrainingDays,
  TrainingPlan.maxTrainingDays,
);

/// Urutan bagian tubuh bawaan dalam satu minggu (pola Hybrid v2/v3),
/// disusun supaya otot yang sama tidak dilatih di dua sesi berurutan.
List<BodyFocus> splitFor(int sessionsPerWeek) => switch (sessionsPerWeek.clamp(
  TrainingPlan.minTrainingDays,
  TrainingPlan.maxTrainingDays,
)) {
  2 => const [BodyFocus.fullBody, BodyFocus.hiit],
  3 => const [BodyFocus.push, BodyFocus.lower, BodyFocus.core],
  4 => const [BodyFocus.upper, BodyFocus.lower, BodyFocus.hiit, BodyFocus.core],
  5 => const [
    BodyFocus.push,
    BodyFocus.lower,
    BodyFocus.pull,
    BodyFocus.hiit,
    BodyFocus.core,
  ],
  _ => const [
    BodyFocus.push,
    BodyFocus.lower,
    BodyFocus.pull,
    BodyFocus.hiit,
    BodyFocus.core,
    BodyFocus.fullBody,
  ],
};

const _pplOrder = [BodyFocus.push, BodyFocus.pull, BodyFocus.lower];

/// Menghasilkan urutan [BodyFocus] sejajar dengan [trainingDays] sesuai [style].
List<BodyFocus> splitForStyle(
  SplitStyle style,
  List<int> trainingDays, {
  Map<int, BodyFocus> customDayFocus = const {},
}) {
  final days = normalizeTrainingDays(trainingDays);
  final count = days.length;
  return switch (style) {
    SplitStyle.fullBody => List<BodyFocus>.filled(count, BodyFocus.fullBody),
    SplitStyle.upperLower => [
      for (var i = 0; i < count; i++)
        i.isEven ? BodyFocus.upper : BodyFocus.lower,
    ],
    SplitStyle.pushPullLegs => [
      for (var i = 0; i < count; i++) _pplOrder[i % _pplOrder.length],
    ],
    SplitStyle.hybrid => splitFor(count),
    SplitStyle.custom => () {
      final fallback = splitFor(count);
      return [
        for (var i = 0; i < count; i++) customDayFocus[days[i]] ?? fallback[i],
      ];
    }(),
  };
}

/// Program opsional [BodyFocus.mobility] untuk hari istirahat sesuai [level].
WorkoutProgram mobilityProgramFor(Level level, {int week = 1}) =>
    _baseFor(BodyFocus.mobility, level, week);

/// Program rotasi harian bawaan sesuai [level] ketika tidak ada rencana aktif.
WorkoutProgram dailyRotationProgramFor(DateTime date, Level level) {
  final day = startOfDay(date);
  final dayNumber =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  final candidates = [
    for (final p in workoutPrograms)
      if (p.level == level) p,
  ];
  return candidates[dayNumber % candidates.length];
}

/// Perubahan takaran per minggu, contoh "+1 putaran". Kosong = takaran dasar.
String weekChange(int week) => switch (week) {
  2 => 'Istirahat lebih singkat',
  3 => 'Tambah 1 putaran',
  4 => 'Tambah 1 putaran, istirahat lebih singkat',
  _ => 'Takaran dasar',
};

/// Program [base] dengan takaran minggu ke-[week] (overload progresif).
/// Protokol riset yang takarannya baku dikembalikan apa adanya.
WorkoutProgram programForWeek(WorkoutProgram base, int week) {
  if (!base.progressive || week <= 1) return base;
  final shorterRest = week == 2 || week == 4;
  final extraRound = week >= 3;
  final rest =
      shorterRest && base.restSeconds > 0
          ? math.max(10, base.restSeconds - 10)
          : base.restSeconds;
  final rounds = base.rounds + (extraRound ? 1 : 0);

  final changes = [
    if (extraRound) '${rounds}x putaran',
    if (rest != base.restSeconds) 'istirahat $rest detik',
  ];
  return base.copyWith(
    id: '${base.id}@m$week',
    rounds: rounds,
    restSeconds: rest,
    description:
        changes.isEmpty
            ? base.description
            : 'Minggu $week: ${changes.join(', ')}',
  );
}

/// Program pustaka untuk satu bagian tubuh. Jika ada beberapa (mis. 2 program
/// seluruh tubuh untuk pemula), digilir per minggu dan kemunculan.
WorkoutProgram _baseFor(
  BodyFocus focus,
  Level level,
  int week, {
  int occurrence = 0,
}) {
  final options = [
    for (final p in workoutPrograms)
      if (p.focus == focus && p.level == level) p,
  ];
  return options[(week - 1 + occurrence) % options.length];
}

DateTime _dateInWeekForWeekday(DateTime weekStart, int weekday) {
  final offset = (weekday - weekStart.weekday + 7) % 7;
  return DateTime(weekStart.year, weekStart.month, weekStart.day + offset);
}

class PlanWeek {
  const PlanWeek({
    required this.number,
    required this.start,
    required this.programs,
    this.weekdays = const [],
    this.dates = const [],
  });

  final int number;
  final DateTime start;
  final List<WorkoutProgram> programs;

  /// Hari latihan dalam seminggu (`1..7`) sejajar dengan [programs].
  final List<int> weekdays;

  /// Tanggal kalender di dalam minggu ini sejajar dengan [programs].
  final List<DateTime> dates;

  DateTime get end => DateTime(start.year, start.month, start.day + 7);
}

List<PlanWeek> buildPlanWeeks(TrainingPlan plan) {
  final s = startOfDay(plan.startedOn);
  final days = plan.trainingDays;
  final split = splitForStyle(
    plan.splitStyle,
    days,
    customDayFocus: plan.customDayFocus,
  );
  return [
    for (var week = 1; week <= TrainingPlan.weeks; week++)
      () {
        final weekStart = DateTime(s.year, s.month, s.day + 7 * (week - 1));
        final seenFocus = <BodyFocus, int>{};
        final programs = <WorkoutProgram>[];
        for (final focus in split) {
          final occurrence = seenFocus[focus] ?? 0;
          seenFocus[focus] = occurrence + 1;
          programs.add(
            programForWeek(
              _baseFor(focus, plan.level, week, occurrence: occurrence),
              week,
            ),
          );
        }
        return PlanWeek(
          number: week,
          start: weekStart,
          programs: programs,
          weekdays: days,
          dates: [for (final wd in days) _dateInWeekForWeekday(weekStart, wd)],
        );
      }(),
  ];
}

class PlanStatus {
  const PlanStatus({
    required this.plan,
    required this.weeks,
    required this.done,
    required this.skipped,
    required this.currentWeek,
  });

  final TrainingPlan plan;
  final List<PlanWeek> weeks;

  /// done[minggu-1][sesi] = sudah dikerjakan.
  final List<List<bool>> done;

  /// skipped[minggu-1][sesi] = sengaja dilewati pengguna.
  final List<List<bool>> skipped;

  /// 1–4; lebih dari 4 berarti rencana sudah lewat.
  final int currentWeek;

  bool get isFinished => currentWeek > TrainingPlan.weeks;

  int get doneCount => done.expand((w) => w).where((d) => d).length;

  int get totalCount => done.fold(0, (t, w) => t + w.length);

  PlanWeek? get thisWeek => isFinished ? null : weeks[currentWeek - 1];

  /// Indeks sesi berikutnya minggu ini yang belum selesai dan belum dilewati.
  int? get nextIndex {
    if (isFinished) return null;
    final weekDone = done[currentWeek - 1];
    final weekSkipped = skipped[currentWeek - 1];
    for (var i = 0; i < weekDone.length; i++) {
      if (!weekDone[i] && !weekSkipped[i]) return i;
    }
    return null;
  }

  WorkoutProgram? get nextProgram {
    final i = nextIndex;
    return i == null ? null : thisWeek!.programs[i];
  }
}

/// Status jadwal harian pada satu tanggal dalam rencana aktif.
enum DayPlanStatus {
  /// Hari latihan terjadwal yang belum diselesaikan.
  workout,

  /// Hari istirahat (dengan tawaran mobilitas jika diaktifkan).
  restMobility,

  /// Target/latihan pada tanggal tersebut sudah diselesaikan.
  completed,

  /// Terdapat sesi terjadwal sebelumnya yang terlewat dan bisa dikerjakan
  /// hari ini atau dilewati tanpa menggeser jadwal minggu berjalan.
  missedCatchUp,
}

/// Hasil penentuan jadwal untuk satu tanggal kalender.
class ScheduledDay {
  const ScheduledDay({
    required this.date,
    required this.status,
    required this.weekNumber,
    required this.totalSessionsInWeek,
    this.program,
    this.focus,
    this.sessionIndex,
    this.scheduledProgram,
    this.missedProgram,
    this.missedDate,
    this.mobilityProgram,
    this.isTrainingDay = false,
    this.isSkipped = false,
    this.isOutsidePlan = false,
  });

  final DateTime date;
  final DayPlanStatus status;

  /// Nomor minggu progresi (1–4), atau 0 jika di luar rentang rencana.
  final int weekNumber;
  final int totalSessionsInWeek;

  /// Program utama yang disarankan untuk ditampilkan pada tanggal ini.
  final WorkoutProgram? program;
  final BodyFocus? focus;

  /// Indeks slot sesi (0-based) dalam minggu berjalan jika hari latihan.
  final int? sessionIndex;

  /// Program terjadwal asli pada hari latihan ini (`null` pada hari istirahat).
  final WorkoutProgram? scheduledProgram;

  /// Program dari sesi sebelumnya di minggu berjalan yang belum dikerjakan
  /// dan belum masuk `skippedDates`.
  final WorkoutProgram? missedProgram;

  /// Tanggal asli dari [missedProgram].
  final DateTime? missedDate;

  /// Program opsional [BodyFocus.mobility] jika hari istirahat & diaktifkan.
  final WorkoutProgram? mobilityProgram;

  final bool isTrainingDay;
  final bool isSkipped;
  final bool isOutsidePlan;

  bool get hasMissedCatchUp => missedProgram != null && missedDate != null;
}

typedef DayPlan = ScheduledDay;

int _dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

class _PoolEntry {
  _PoolEntry(this.dayNumber, this.programId);

  final int dayNumber;
  final String programId;
}

/// Sesi rencana dianggap selesai jika programnya (varian minggu itu)
/// dikerjakan di dalam rentang minggu tersebut. Pencocokan dilakukan dua tahap:
/// (1) kecocokan tanggal yang tepat, lalu (2) pencocokan fleksibel dalam minggu
/// yang sama (catch-up). Satu sesi latihan hanya menandai satu slot rencana.
PlanStatus computePlanStatus(
  TrainingPlan plan,
  List<WorkoutSession> sessions,
  DateTime now,
) {
  final weeks = buildPlanWeeks(plan);
  final days = _dayNumber(now) - _dayNumber(plan.startedOn);
  final currentWeek = days < 0 ? 1 : days ~/ 7 + 1;

  final done = <List<bool>>[];
  final skipped = <List<bool>>[];
  for (final week in weeks) {
    final pool = [
      for (final s in sessions)
        if (!s.startedAt.isBefore(week.start) && s.startedAt.isBefore(week.end))
          _PoolEntry(_dayNumber(s.startedAt), migrateLegacyProgramId(s.programId)),
    ];
    final weekDone = List<bool>.filled(week.programs.length, false);
    final weekSkipped = [
      for (final date in week.dates) plan.isDateSkipped(date),
    ];

    // Tahap 1: cocokkan sesi yang dikerjakan tepat pada tanggal jadwalnya.
    for (var i = 0; i < week.programs.length; i++) {
      final slotDay = _dayNumber(week.dates[i]);
      final id = week.programs[i].id;
      final match = pool.indexWhere(
        (entry) => entry.dayNumber == slotDay && entry.programId == id,
      );
      if (match >= 0) {
        pool.removeAt(match);
        weekDone[i] = true;
      }
    }

    // Tahap 2: cocokkan sisa sesi minggu tersebut (catch-up / fleksibel),
    // utamakan slot yang tidak dilewati dalam urutan kronologis tanggal.
    final chronoIndices = List<int>.generate(week.programs.length, (i) => i)
      ..sort((a, b) => week.dates[a].compareTo(week.dates[b]));

    void matchRemaining({required bool includeSkipped}) {
      for (final i in chronoIndices) {
        if (weekDone[i]) continue;
        if (!includeSkipped && weekSkipped[i]) continue;
        final id = week.programs[i].id;
        final match = pool.indexWhere((entry) => entry.programId == id);
        if (match >= 0) {
          pool.removeAt(match);
          weekDone[i] = true;
        }
      }
    }

    matchRemaining(includeSkipped: false);
    matchRemaining(includeSkipped: true);

    done.add(weekDone);
    skipped.add(weekSkipped);
  }
  return PlanStatus(
    plan: plan,
    weeks: weeks,
    done: done,
    skipped: skipped,
    currentWeek: currentWeek,
  );
}

ScheduledDay _buildScheduledDay({
  required TrainingPlan plan,
  required PlanStatus status,
  required Set<int> workedOutDays,
  required DateTime day,
  required int? referenceDayNumber,
}) {
  final dayNum = _dayNumber(day);
  final offset = dayNum - _dayNumber(plan.startedOn);
  final workedOutOnDay = workedOutDays.contains(dayNum);

  if (offset < 0 || offset >= TrainingPlan.weeks * 7) {
    return ScheduledDay(
      date: day,
      status:
          workedOutOnDay
              ? DayPlanStatus.completed
              : DayPlanStatus.restMobility,
      weekNumber: 0,
      totalSessionsInWeek: plan.sessionsPerWeek,
      isOutsidePlan: true,
    );
  }

  final weekIndex = offset ~/ 7;
  final weekNumber = weekIndex + 1;
  final week = status.weeks[weekIndex];
  final weekDone = status.done[weekIndex];
  final weekSkipped = status.skipped[weekIndex];
  final slotIndex = week.weekdays.indexOf(day.weekday);
  final isTrainingDay = slotIndex >= 0;
  final scheduledProgram = isTrainingDay ? week.programs[slotIndex] : null;
  final isSkipped = isTrainingDay && weekSkipped[slotIndex];
  final isSlotDone = isTrainingDay && weekDone[slotIndex];
  final mobility =
      plan.offerRestDayMobility
          ? mobilityProgramFor(plan.level, week: weekNumber)
          : null;

  // Cari sesi terlewat paling awal di minggu berjalan sebelum [day].
  WorkoutProgram? earlierMissedProgram;
  DateTime? earlierMissedDate;
  if (referenceDayNumber != null && dayNum == referenceDayNumber) {
    final chronoIndices = List<int>.generate(week.programs.length, (i) => i)
      ..sort((a, b) => week.dates[a].compareTo(week.dates[b]));
    for (final i in chronoIndices) {
      final slotDate = week.dates[i];
      if (_dayNumber(slotDate) < dayNum && !weekDone[i] && !weekSkipped[i]) {
        earlierMissedProgram = week.programs[i];
        earlierMissedDate = slotDate;
        break;
      }
    }
  }

  // Tanggal di masa lalu terhadap referenceNow.
  if (referenceDayNumber != null && dayNum < referenceDayNumber) {
    if (isTrainingDay) {
      if (isSlotDone) {
        return ScheduledDay(
          date: day,
          status: DayPlanStatus.completed,
          weekNumber: weekNumber,
          totalSessionsInWeek: plan.sessionsPerWeek,
          program: scheduledProgram,
          focus: scheduledProgram!.focus,
          sessionIndex: slotIndex,
          scheduledProgram: scheduledProgram,
          isTrainingDay: true,
        );
      }
      if (isSkipped) {
        return ScheduledDay(
          date: day,
          status: DayPlanStatus.restMobility,
          weekNumber: weekNumber,
          totalSessionsInWeek: plan.sessionsPerWeek,
          program: mobility,
          focus: mobility?.focus,
          sessionIndex: slotIndex,
          scheduledProgram: scheduledProgram,
          mobilityProgram: mobility,
          isTrainingDay: true,
          isSkipped: true,
        );
      }
      return ScheduledDay(
        date: day,
        status: DayPlanStatus.missedCatchUp,
        weekNumber: weekNumber,
        totalSessionsInWeek: plan.sessionsPerWeek,
        program: scheduledProgram,
        focus: scheduledProgram!.focus,
        sessionIndex: slotIndex,
        scheduledProgram: scheduledProgram,
        missedProgram: scheduledProgram,
        missedDate: day,
        isTrainingDay: true,
      );
    }
    return ScheduledDay(
      date: day,
      status:
          workedOutOnDay
              ? DayPlanStatus.completed
              : DayPlanStatus.restMobility,
      weekNumber: weekNumber,
      totalSessionsInWeek: plan.sessionsPerWeek,
      program: mobility,
      focus: mobility?.focus,
      mobilityProgram: mobility,
    );
  }

  // Tanggal hari ini (atau netral / masa depan).
  if (isTrainingDay) {
    if (isSlotDone) {
      return ScheduledDay(
        date: day,
        status: DayPlanStatus.completed,
        weekNumber: weekNumber,
        totalSessionsInWeek: plan.sessionsPerWeek,
        program: scheduledProgram,
        focus: scheduledProgram!.focus,
        sessionIndex: slotIndex,
        scheduledProgram: scheduledProgram,
        missedProgram: earlierMissedProgram,
        missedDate: earlierMissedDate,
        isTrainingDay: true,
      );
    }
    if (isSkipped) {
      return ScheduledDay(
        date: day,
        status: DayPlanStatus.restMobility,
        weekNumber: weekNumber,
        totalSessionsInWeek: plan.sessionsPerWeek,
        program: mobility,
        focus: mobility?.focus,
        sessionIndex: slotIndex,
        scheduledProgram: scheduledProgram,
        missedProgram: earlierMissedProgram,
        missedDate: earlierMissedDate,
        mobilityProgram: mobility,
        isTrainingDay: true,
        isSkipped: true,
      );
    }
    return ScheduledDay(
      date: day,
      status: DayPlanStatus.workout,
      weekNumber: weekNumber,
      totalSessionsInWeek: plan.sessionsPerWeek,
      program: scheduledProgram,
      focus: scheduledProgram!.focus,
      sessionIndex: slotIndex,
      scheduledProgram: scheduledProgram,
      missedProgram: earlierMissedProgram,
      missedDate: earlierMissedDate,
      isTrainingDay: true,
    );
  }

  // Hari istirahat (bukan hari latihan).
  if (workedOutOnDay) {
    return ScheduledDay(
      date: day,
      status: DayPlanStatus.completed,
      weekNumber: weekNumber,
      totalSessionsInWeek: plan.sessionsPerWeek,
      program: mobility,
      focus: mobility?.focus,
      missedProgram: earlierMissedProgram,
      missedDate: earlierMissedDate,
      mobilityProgram: mobility,
    );
  }

  if (earlierMissedProgram != null && earlierMissedDate != null) {
    return ScheduledDay(
      date: day,
      status: DayPlanStatus.missedCatchUp,
      weekNumber: weekNumber,
      totalSessionsInWeek: plan.sessionsPerWeek,
      program: earlierMissedProgram,
      focus: earlierMissedProgram.focus,
      missedProgram: earlierMissedProgram,
      missedDate: earlierMissedDate,
      mobilityProgram: mobility,
    );
  }

  return ScheduledDay(
    date: day,
    status: DayPlanStatus.restMobility,
    weekNumber: weekNumber,
    totalSessionsInWeek: plan.sessionsPerWeek,
    program: mobility,
    focus: mobility?.focus,
    mobilityProgram: mobility,
  );
}

/// Menentukan jadwal untuk satu tanggal [date]. Jika [now] tidak diberikan,
/// [date] diperlakukan sebagai hari berjalan sehingga catch-up ikut dievaluasi.
ScheduledDay dayPlanForDate(
  TrainingPlan plan,
  List<WorkoutSession> sessions,
  DateTime date, {
  DateTime? now,
}) {
  final day = startOfDay(date);
  final ref = startOfDay(now ?? day);
  final status = computePlanStatus(plan, sessions, ref);
  final workedOutDays = {for (final s in sessions) _dayNumber(s.startedAt)};
  return _buildScheduledDay(
    plan: plan,
    status: status,
    workedOutDays: workedOutDays,
    day: day,
    referenceDayNumber: _dayNumber(ref),
  );
}

/// Menghasilkan daftar [ScheduledDay] secara inklusif untuk rentang
/// `[start .. end]` — dirancang siap pakai untuk tampilan pratinjau & Fase 4
/// (Kalender in-app dan Notifikasi Pintar).
List<ScheduledDay> scheduledDaysForRange(
  TrainingPlan plan,
  List<WorkoutSession> sessions,
  DateTime start,
  DateTime end, {
  DateTime? now,
}) {
  final first = startOfDay(start);
  final last = startOfDay(end);
  if (last.isBefore(first)) return const [];

  final ref = now == null ? null : startOfDay(now);
  final status = computePlanStatus(plan, sessions, ref ?? first);
  final workedOutDays = {for (final s in sessions) _dayNumber(s.startedAt)};
  final refNum = ref == null ? null : _dayNumber(ref);

  final totalDays = _dayNumber(last) - _dayNumber(first) + 1;
  return [
    for (var i = 0; i < totalDays; i++)
      _buildScheduledDay(
        plan: plan,
        status: status,
        workedOutDays: workedOutDays,
        day: DateTime(first.year, first.month, first.day + i),
        referenceDayNumber: refNum,
      ),
  ];
}
