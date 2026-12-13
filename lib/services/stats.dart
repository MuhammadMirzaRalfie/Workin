import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../models/workout_session.dart';

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Minggu dimulai hari Senin.
DateTime startOfWeek(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

class ActivityTotal {
  const ActivityTotal({
    required this.calories,
    required this.seconds,
    required this.sessions,
  });

  static const zero = ActivityTotal(calories: 0, seconds: 0, sessions: 0);

  final double calories;
  final int seconds;
  final int sessions;

  int get minutes => (seconds / 60).round();
}

/// Total aktivitas untuk sesi yang dimulai di rentang [from, to).
ActivityTotal totalBetween(
  Iterable<WorkoutSession> sessions,
  DateTime from,
  DateTime to,
) {
  var calories = 0.0;
  var seconds = 0;
  var count = 0;
  for (final s in sessions) {
    if (!s.startedAt.isBefore(from) && s.startedAt.isBefore(to)) {
      calories += s.calories;
      seconds += s.durationSeconds;
      count++;
    }
  }
  return ActivityTotal(calories: calories, seconds: seconds, sessions: count);
}

/// Tujuh total harian (Senin–Minggu) untuk minggu yang memuat [now].
List<ActivityTotal> dailyTotalsForWeek(
  Iterable<WorkoutSession> sessions,
  DateTime now,
) {
  final monday = startOfWeek(now);
  return List.generate(7, (i) {
    final day = DateTime(monday.year, monday.month, monday.day + i);
    final next = DateTime(day.year, day.month, day.day + 1);
    return totalBetween(sessions, day, next);
  });
}

/// Ringkasan streak latihan saat ini dan rekor terbaik sepanjang waktu.
class StreakSummary {
  const StreakSummary({
    required this.currentStreak,
    required this.bestStreak,
    required this.activeToday,
    required this.scheduleBased,
  });

  /// Jumlah hari latihan aktif beruntun saat ini.
  final int currentStreak;

  /// Jumlah hari latihan aktif beruntun tertinggi sepanjang riwayat.
  final int bestStreak;

  /// `true` jika pengguna sudah menyelesaikan minimal satu sesi hari ini.
  final bool activeToday;

  /// `true` jika perhitungan mengikuti jadwal aktif [TrainingPlan]
  /// (hari istirahat & tanggal dilewati tidak memutus streak).
  final bool scheduleBased;
}

bool _isExcusedOffDay(DateTime day, TrainingPlan? plan) {
  if (plan == null) return false;
  if (day.isBefore(plan.startedOn)) return false;
  return !plan.isTrainingWeekday(day.weekday) || plan.isDateSkipped(day);
}

/// Menghitung `currentStreak` dan `bestStreak` dari riwayat [sessions] pada [now].
///
/// Aturan perhitungan:
/// - Hanya sesi hingga tanggal [now] yang dihitung; beberapa sesi di tanggal
///   yang sama dihitung sebagai 1 hari latihan aktif.
/// - **Tanpa [plan]**: streak menghitung hari kalender berturut-turut tanpa jeda.
///   Jika hari ini belum latihan tetapi kemarin latihan, streak tetap berlanjut
///   menunggu hari ini berakhir.
/// - **Dengan [plan]**: mulai sejak `plan.startedOn`, hari istirahat (di luar
///   `plan.trainingDays`) dan tanggal yang sengaja dilewati (`plan.skippedDates`)
///   tidak memutus streak. Jika pengguna tetap berlatih di hari istirahat
///   (mis. mobilitas sukarela), hari tersebut tetap menambah streak.
StreakSummary computeStreak(
  List<WorkoutSession> sessions,
  DateTime now, {
  TrainingPlan? plan,
}) {
  final today = startOfDay(now);
  final trainedDays = <DateTime>{};
  for (final s in sessions) {
    final day = startOfDay(s.startedAt);
    if (!day.isAfter(today)) {
      trainedDays.add(day);
    }
  }

  if (trainedDays.isEmpty) {
    return StreakSummary(
      currentStreak: 0,
      bestStreak: 0,
      activeToday: false,
      scheduleBased: plan != null,
    );
  }

  final sortedDays = trainedDays.toList()..sort();
  final earliest = sortedDays.first;
  final activeToday = trainedDays.contains(today);

  // Hitung currentStreak mundur dari hari ini.
  var current = activeToday ? 1 : 0;
  var cursor = DateTime(today.year, today.month, today.day - 1);
  while (!cursor.isBefore(earliest)) {
    if (trainedDays.contains(cursor)) {
      current++;
    } else if (!_isExcusedOffDay(cursor, plan)) {
      break;
    }
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }

  // Hitung bestStreak maju dari tanggal sesi paling awal hingga hari ini.
  var best = 0;
  var run = 0;
  var scan = earliest;
  while (!scan.isAfter(today)) {
    if (trainedDays.contains(scan)) {
      run++;
      if (run > best) best = run;
    } else if (!_isExcusedOffDay(scan, plan)) {
      run = 0;
    }
    scan = DateTime(scan.year, scan.month, scan.day + 1);
  }

  return StreakSummary(
    currentStreak: current,
    bestStreak: best,
    activeToday: activeToday,
    scheduleBased: plan != null,
  );
}

/// Distribusi aktivitas untuk satu kategori [BodyFocus] pada rentang waktu.
class CategoryBalanceEntry {
  const CategoryBalanceEntry({
    required this.focus,
    required this.sessions,
    required this.seconds,
    required this.calories,
    required this.share,
    required this.minuteShare,
  });

  final BodyFocus focus;
  final int sessions;
  final int seconds;
  final double calories;

  /// Proporsi jumlah sesi (0.0–1.0) terhadap total sesi di rentang waktu.
  final double share;

  /// Proporsi durasi (0.0–1.0) terhadap total detik di rentang waktu.
  final double minuteShare;

  int get minutes => (seconds / 60).round();

  int get percent => (share * 100).round();
}

/// Menghitung distribusi sesi dan menit untuk 8 kategori [BodyFocus] dalam
/// [days] hari terakhir (termasuk hari [now]).
List<CategoryBalanceEntry> computeCategoryBalance(
  List<WorkoutSession> sessions,
  DateTime now, {
  int days = 30,
}) {
  final windowDays = days < 1 ? 1 : days;
  final today = startOfDay(now);
  final to = DateTime(today.year, today.month, today.day + 1);
  final from = DateTime(today.year, today.month, today.day - (windowDays - 1));

  final sessionCounts = {for (final f in BodyFocus.values) f: 0};
  final secondsTotals = {for (final f in BodyFocus.values) f: 0};
  final calorieTotals = {for (final f in BodyFocus.values) f: 0.0};

  var totalSessions = 0;
  var totalSeconds = 0;

  for (final s in sessions) {
    if (s.startedAt.isBefore(from) || !s.startedAt.isBefore(to)) continue;
    final focus =
        s.focus ?? programById(s.programId)?.focus ?? BodyFocus.fullBody;
    sessionCounts[focus] = sessionCounts[focus]! + 1;
    secondsTotals[focus] = secondsTotals[focus]! + s.durationSeconds;
    calorieTotals[focus] = calorieTotals[focus]! + s.calories;
    totalSessions++;
    totalSeconds += s.durationSeconds;
  }

  return [
    for (final focus in BodyFocus.values)
      CategoryBalanceEntry(
        focus: focus,
        sessions: sessionCounts[focus]!,
        seconds: secondsTotals[focus]!,
        calories: calorieTotals[focus]!,
        share: totalSessions == 0 ? 0.0 : sessionCounts[focus]! / totalSessions,
        minuteShare:
            totalSeconds == 0 ? 0.0 : secondsTotals[focus]! / totalSeconds,
      ),
  ];
}

/// Total aktivitas untuk satu bulan kalender.
class MonthlyTotal {
  const MonthlyTotal({
    required this.year,
    required this.month,
    required this.total,
  });

  final int year;
  final int month;
  final ActivityTotal total;

  DateTime get monthStart => DateTime(year, month, 1);
}

/// Menghitung total bulanan (sesi, menit, kalori) untuk [months] bulan terakhir
/// hingga bulan pada [now], terurut kronologis dari paling lama ke terbaru.
List<MonthlyTotal> monthlyTotals(
  List<WorkoutSession> sessions,
  DateTime now, {
  int months = 6,
}) {
  final count = months < 1 ? 1 : months;
  return List.generate(count, (i) {
    final offset = count - 1 - i;
    final from = DateTime(now.year, now.month - offset, 1);
    final to = DateTime(from.year, from.month + 1, 1);
    return MonthlyTotal(
      year: from.year,
      month: from.month,
      total: totalBetween(sessions, from, to),
    );
  });
}
