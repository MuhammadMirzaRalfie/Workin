import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../models/workout_session.dart';
import 'plan_builder.dart';
import 'stats.dart';

/// Jenis notifikasi pintar yang dijadwalkan untuk suatu tanggal.
enum ReminderKind { workout, streak }

/// ID notifikasi deterministik untuk pengingat latihan harian (mis. `20261213`).
int workoutNotificationId(DateTime date) =>
    date.year * 10000 + date.month * 100 + date.day;

/// ID notifikasi deterministik untuk pengingat jaga streak (mis. `30261213`).
int streakNotificationId(DateTime date) =>
    workoutNotificationId(date) + 10000000;

/// Satu item notifikasi terjadwal hasil perencanaan murni [buildSmartReminderPlan].
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.kind,
    required this.date,
    required this.scheduledAt,
    required this.title,
    required this.body,
    required this.programId,
    required this.durationMinutes,
  });

  final int id;
  final ReminderKind kind;
  final DateTime date;
  final DateTime scheduledAt;
  final String title;
  final String body;
  final String programId;
  final int durationMinutes;
}

/// Jadwal pengingat latihan mingguan & pengingat jaga streak malam.
class ReminderSettings {
  const ReminderSettings({
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.weekdays,
    this.streakReminderEnabled = false,
    this.streakHour = 20,
    this.streakMinute = 0,
  });

  /// Hari bawaan mengikuti target mingguan, dengan jeda di antaranya.
  factory ReminderSettings.defaultsFor(int weeklyTargetDays) => ReminderSettings(
    enabled: false,
    hour: 17,
    minute: 0,
    weekdays: switch (weeklyTargetDays) {
      <= 1 => {DateTime.wednesday},
      2 => {DateTime.tuesday, DateTime.friday},
      3 => {DateTime.monday, DateTime.wednesday, DateTime.friday},
      4 => {
        DateTime.monday,
        DateTime.tuesday,
        DateTime.thursday,
        DateTime.friday,
      },
      5 => {for (var d = DateTime.monday; d <= DateTime.friday; d++) d},
      6 => {for (var d = DateTime.monday; d <= DateTime.saturday; d++) d},
      _ => {for (var d = DateTime.monday; d <= DateTime.sunday; d++) d},
    },
    streakReminderEnabled: false,
    streakHour: 20,
    streakMinute: 0,
  );

  final bool enabled;
  final int hour;
  final int minute;

  /// 1 = Senin … 7 = Minggu (sama dengan [DateTime.weekday]).
  final Set<int> weekdays;

  /// Aktifkan pengingat malam opsional untuk menjaga streak di hari terjadwal.
  final bool streakReminderEnabled;
  final int streakHour;
  final int streakMinute;

  ReminderSettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    Set<int>? weekdays,
    bool? streakReminderEnabled,
    int? streakHour,
    int? streakMinute,
  }) => ReminderSettings(
    enabled: enabled ?? this.enabled,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    weekdays: weekdays ?? this.weekdays,
    streakReminderEnabled: streakReminderEnabled ?? this.streakReminderEnabled,
    streakHour: streakHour ?? this.streakHour,
    streakMinute: streakMinute ?? this.streakMinute,
  );

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'hour': hour,
    'minute': minute,
    'weekdays': (weekdays.toList()..sort()),
    'streakReminderEnabled': streakReminderEnabled,
    'streakHour': streakHour,
    'streakMinute': streakMinute,
  };

  /// Kompatibel penuh dengan JSON [ReminderSettings] lama tanpa field streak.
  factory ReminderSettings.fromJson(Map<String, dynamic> json) =>
      ReminderSettings(
        enabled: json['enabled'] as bool? ?? false,
        hour: (json['hour'] as num?)?.toInt() ?? 17,
        minute: (json['minute'] as num?)?.toInt() ?? 0,
        weekdays: {
          for (final d in (json['weekdays'] as List<dynamic>? ?? const []))
            (d as num).toInt(),
        },
        streakReminderEnabled: json['streakReminderEnabled'] as bool? ?? false,
        streakHour: (json['streakHour'] as num?)?.toInt() ?? 20,
        streakMinute: (json['streakMinute'] as num?)?.toInt() ?? 0,
      );
}

/// Fungsi murni untuk menghitung daftar notifikasi pintar 7–14 hari ke depan.
///
/// - Menggunakan [TrainingPlan] aktif (termasuk progresi minggu & catch-up),
///   atau jatuh ke program rotasi harian jika tidak ada rencana aktif.
/// - Menerapkan **Smart Skip**: tanggal yang sudah memiliki sesi selesai
///   otomatis dilewati (baik notifikasi utama maupun pengingat streak).
/// - Jika [ReminderSettings.streakReminderEnabled] aktif, menjadwalkan
///   notifikasi malam khusus hari latihan terjadwal yang belum selesai.
List<ScheduledReminder> buildSmartReminderPlan({
  required ReminderSettings settings,
  required DateTime now,
  required Level level,
  TrainingPlan? plan,
  List<WorkoutSession> sessions = const [],
  int horizonDays = 14,
}) {
  if (!settings.enabled || horizonDays <= 0) return const [];

  final effectiveHorizon = horizonDays.clamp(1, 30);
  final today = startOfDay(now);
  final endDay = DateTime(
    today.year,
    today.month,
    today.day + effectiveHorizon - 1,
  );

  final completedDays = {for (final s in sessions) planDateKey(s.startedAt)};

  final scheduledByDate = <String, ScheduledDay>{};
  if (plan != null) {
    final range = scheduledDaysForRange(
      plan,
      sessions,
      today,
      endDay,
      now: now,
    );
    for (final day in range) {
      scheduledByDate[planDateKey(day.date)] = day;
    }
  }

  final items = <ScheduledReminder>[];

  for (var i = 0; i < effectiveHorizon; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    final key = planDateKey(day);

    // Smart Skip: sudah menyelesaikan sesi pada tanggal ini.
    if (completedDays.contains(key)) continue;

    final dayPlan = scheduledByDate[key];
    WorkoutProgram? program;
    var isScheduledWorkoutDay = false;
    var isMobilityOnly = false;
    var isMissedCatchUp = false;
    int? weekNumber;

    if (dayPlan != null && !dayPlan.isOutsidePlan) {
      switch (dayPlan.status) {
        case DayPlanStatus.completed:
          continue;
        case DayPlanStatus.workout:
          program = dayPlan.program;
          isScheduledWorkoutDay = program != null;
          weekNumber = dayPlan.weekNumber;
        case DayPlanStatus.missedCatchUp:
          program = dayPlan.program;
          isScheduledWorkoutDay = program != null;
          isMissedCatchUp = true;
          weekNumber = dayPlan.weekNumber;
        case DayPlanStatus.restMobility:
          if (dayPlan.mobilityProgram != null &&
              settings.weekdays.contains(day.weekday)) {
            program = dayPlan.mobilityProgram;
            isMobilityOnly = true;
            weekNumber = dayPlan.weekNumber;
          }
      }
    } else if (settings.weekdays.contains(day.weekday)) {
      program = dailyRotationProgramFor(day, level);
      isScheduledWorkoutDay = true;
    }

    if (program == null) continue;

    final minutes = program.totalMinutes;
    final workoutAt = DateTime(
      day.year,
      day.month,
      day.day,
      settings.hour,
      settings.minute,
    );

    if (workoutAt.isAfter(now)) {
      final title =
          isMobilityOnly
              ? 'Pemulihan: ${program.name} ($minutes mnt)'
              : 'Waktunya ${program.name} ($minutes mnt)';
      final body =
          isMobilityOnly
              ? 'Hari istirahat · Mobilitas ringan agar tubuh lebih rileks.'
              : isMissedCatchUp
              ? 'Sesi terlewat minggu $weekNumber · ${program.focus.label}. Ketuk untuk mulai.'
              : weekNumber != null
              ? 'Minggu $weekNumber · ${program.focus.label}. Ketuk untuk mulai.'
              : 'Fokus ${program.focus.label} · ${program.level.label}. Ketuk untuk mulai.';

      items.add(
        ScheduledReminder(
          id: workoutNotificationId(day),
          kind: ReminderKind.workout,
          date: day,
          scheduledAt: workoutAt,
          title: title,
          body: body,
          programId: program.id,
          durationMinutes: minutes,
        ),
      );
    }

    if (isScheduledWorkoutDay && settings.streakReminderEnabled) {
      final streakAt = DateTime(
        day.year,
        day.month,
        day.day,
        settings.streakHour,
        settings.streakMinute,
      );
      if (streakAt.isAfter(now)) {
        items.add(
          ScheduledReminder(
            id: streakNotificationId(day),
            kind: ReminderKind.streak,
            date: day,
            scheduledAt: streakAt,
            title: 'Jaga streak latihanmu',
            body:
                '${program.name} ($minutes mnt) belum selesai hari ini. '
                'Masih ada waktu untuk mulai.',
            programId: program.id,
            durationMinutes: minutes,
          ),
        );
      }
    }
  }

  return items;
}

/// Pemasang notifikasi. Dipisah supaya tes tidak butuh plugin.
abstract class ReminderScheduler {
  /// Minta izin notifikasi (Android 13+). true jika diizinkan.
  Future<bool> requestPermission();

  /// Ganti semua jadwal dengan [settings] dan daftar notifikasi pintar [plan].
  Future<void> apply(
    ReminderSettings settings, {
    List<ScheduledReminder> plan = const [],
  });

  /// Smart Skip: batalkan notifikasi latihan & streak untuk tanggal [date].
  Future<void> cancelForDate(DateTime date);
}

class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> apply(
    ReminderSettings settings, {
    List<ScheduledReminder> plan = const [],
  }) async {}

  @override
  Future<void> cancelForDate(DateTime date) async {}
}

/// Notifikasi lokal pintar lewat flutter_local_notifications.
class LocalReminderScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _workoutDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'pengingat_latihan',
      'Pengingat latihan',
      channelDescription: 'Pengingat jadwal latihan harian yang kamu pilih',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static const _streakDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'pengingat_streak',
      'Pengingat jaga streak',
      channelDescription:
          'Pengingat malam jika jadwal latihan hari ini belum selesai',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(_deviceLocation());
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        ),
      );
      _ready = true;
    } catch (_) {
      // Platform tanpa dukungan notifikasi; pengingat dinonaktifkan.
    }
  }

  /// Lokasi zona waktu dengan offset sama seperti HP. Indonesia tidak
  /// memakai DST, jadi pencocokan offset sudah tepat.
  static tz.Location _deviceLocation() {
    final offset = DateTime.now().timeZoneOffset.inMilliseconds;
    const preferred = ['Asia/Jakarta', 'Asia/Makassar', 'Asia/Jayapura'];
    final now = DateTime.now().millisecondsSinceEpoch;
    bool matches(tz.Location l) => l.timeZone(now).offset == offset;
    for (final name in preferred) {
      final location = tz.getLocation(name);
      if (matches(location)) return location;
    }
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (matches(location)) return location;
    }
    return tz.UTC;
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    return await android?.requestNotificationsPermission() ?? true;
  }

  @override
  Future<void> apply(
    ReminderSettings settings, {
    List<ScheduledReminder> plan = const [],
  }) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      if (!settings.enabled) return;

      for (final item in plan) {
        final scheduled = tz.TZDateTime(
          tz.local,
          item.scheduledAt.year,
          item.scheduledAt.month,
          item.scheduledAt.day,
          item.scheduledAt.hour,
          item.scheduledAt.minute,
        );
        if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) continue;
        await _plugin.zonedSchedule(
          item.id,
          item.title,
          item.body,
          scheduled,
          item.kind == ReminderKind.streak ? _streakDetails : _workoutDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {
      // Gagal memasang jadwal (mis. izin dicabut); tidak menghentikan app.
    }
  }

  @override
  Future<void> cancelForDate(DateTime date) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(workoutNotificationId(date));
      await _plugin.cancel(streakNotificationId(date));
    } catch (_) {
      // Abaikan jika platform tidak mendukung pembatalan notifikasi.
    }
  }
}
