import 'dart:convert';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/services.dart';

import '../data/workout_library.dart';
import '../models/custom_workout.dart';
import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../models/weight_entry.dart';
import '../models/workout_session.dart';
import '../state/app_state.dart';
import 'reminders.dart';
import 'stats.dart';

/// Nama aplikasi resmi pada berkas cadangan JSON.
const backupAppName = 'Workin';

/// Versi skema cadangan JSON saat ini (Workin v3).
const backupSchemaVersion = AppState.currentSchemaVersion;

/// Kesalahan validasi cadangan JSON dengan pesan Bahasa Indonesia yang lugas.
class BackupValidationException implements Exception {
  const BackupValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Hasil parsing & validasi cadangan JSON yang siap dipulihkan ke [AppState].
class BackupPayload {
  const BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.weightKg,
    required this.weeklyTargetDays,
    required this.level,
    required this.themeMode,
    required this.voiceEnabled,
    required this.levelChangedAt,
    required this.adviceDismissedAt,
    required this.plan,
    required this.sessions,
    required this.customWorkouts,
    required this.reminder,
    required this.weightLog,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final double? weightKg;
  final int weeklyTargetDays;
  final Level level;
  final ThemeMode themeMode;
  final bool voiceEnabled;
  final DateTime? levelChangedAt;
  final DateTime? adviceDismissedAt;
  final TrainingPlan? plan;
  final List<WorkoutSession> sessions;
  final List<CustomWorkout> customWorkouts;
  final ReminderSettings? reminder;
  final List<WeightEntry> weightLog;

  int get sessionCount => sessions.length;
  int get customWorkoutCount => customWorkouts.length;
  int get weightLogCount => weightLog.length;
  bool get hasPlan => plan != null;
}

const _knownDataKeys = <String>{
  'weightKg',
  'weeklyTargetDays',
  'level',
  'themeMode',
  'voiceEnabled',
  'levelChangedAt',
  'adviceDismissedAt',
  'plan',
  'sessions',
  'customWorkouts',
  'reminder',
  'weightLog',
};

/// Mengekspor seluruh data lokal [state] menjadi teks JSON berversi skema.
String exportBackupJson(AppState state, {bool pretty = true}) {
  final payload = <String, dynamic>{
    'app': backupAppName,
    'schemaVersion': backupSchemaVersion,
    'exportedAt': state.now.toIso8601String(),
    'data': <String, dynamic>{
      'weightKg': state.weightKg,
      'weeklyTargetDays': state.weeklyTargetDays,
      'level': state.level.name,
      'themeMode': state.themeMode.name,
      'voiceEnabled': state.voiceEnabled,
      'levelChangedAt': state.levelChangedAt?.toIso8601String(),
      'adviceDismissedAt': state.adviceDismissedAt?.toIso8601String(),
      'plan': state.plan?.toJson(),
      'sessions': [for (final s in state.sessions) s.toJson()],
      'customWorkouts': [for (final w in state.customWorkouts) w.toJson()],
      'reminder': state.savedReminder?.toJson(),
      'weightLog': [for (final w in state.weightLog) w.toJson()],
    },
  };
  return pretty
      ? const JsonEncoder.withIndent('  ').convert(payload)
      : jsonEncode(payload);
}

DateTime _parseDateStrict(Object? raw, String fieldError) {
  if (raw is! String || raw.trim().isEmpty) {
    throw BackupValidationException(fieldError);
  }
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) {
    throw BackupValidationException(fieldError);
  }
  return parsed;
}

DateTime? _parseOptionalDate(Object? raw, String fieldError) {
  if (raw == null) return null;
  return _parseDateStrict(raw, fieldError);
}

int _parseIntStrict(Object? raw, String fieldError) {
  if (raw is int) return raw;
  throw BackupValidationException(fieldError);
}

double _parseDoubleStrict(Object? raw, String fieldError) {
  if (raw is num && raw.isFinite) return raw.toDouble();
  throw BackupValidationException(fieldError);
}

WorkoutSession _parseAndMigrateSession(Object? raw, int index) {
  final label = 'riwayat sesi #${index + 1}';
  if (raw is! Map) {
    throw BackupValidationException('Data $label tidak valid.');
  }
  final map = Map<String, dynamic>.from(raw);
  final id = map['id'];
  final programId = map['programId'];
  final programName = map['programName'];
  if (id is! String ||
      id.trim().isEmpty ||
      programId is! String ||
      programId.trim().isEmpty ||
      programName is! String ||
      programName.trim().isEmpty) {
    throw BackupValidationException('Data $label tidak lengkap.');
  }

  final startedAt = _parseDateStrict(
    map['startedAt'],
    'Tanggal pada $label tidak valid.',
  );
  final durationSeconds = _parseIntStrict(
    map['durationSeconds'],
    'Durasi pada $label tidak valid.',
  );
  if (durationSeconds < 0) {
    throw BackupValidationException('Durasi pada $label tidak boleh negatif.');
  }
  final calories = _parseDoubleStrict(
    map['calories'],
    'Kalori pada $label tidak valid.',
  );
  if (calories < 0) {
    throw BackupValidationException('Kalori pada $label tidak boleh negatif.');
  }
  final rawExercisesDone = map['exercisesDone'];
  final exercisesDone =
      rawExercisesDone == null
          ? 0
          : _parseIntStrict(
            rawExercisesDone,
            'Jumlah gerakan pada $label tidak valid.',
          );
  if (exercisesDone < 0) {
    throw BackupValidationException(
      'Jumlah gerakan pada $label tidak boleh negatif.',
    );
  }

  final rawFocus = map['focus'];
  if (rawFocus != null && rawFocus is! String) {
    throw BackupValidationException('Kategori otot pada $label tidak valid.');
  }
  final rawEffort = map['effort'];
  if (rawEffort != null &&
      (rawEffort is! String || !Effort.values.asNameMap().containsKey(rawEffort))) {
    throw BackupValidationException('Penilaian usaha pada $label tidak valid.');
  }

  final rawRecords = map['records'];
  final records = <ExerciseRecord>[];
  if (rawRecords != null) {
    if (rawRecords is! List) {
      throw BackupValidationException('Catatan rekor pada $label rusak.');
    }
    for (var j = 0; j < rawRecords.length; j++) {
      final item = rawRecords[j];
      if (item is! Map) {
        throw BackupValidationException(
          'Catatan rekor #${j + 1} pada $label rusak.',
        );
      }
      final rMap = Map<String, dynamic>.from(item);
      final exId = rMap['exerciseId'];
      final exName = rMap['exerciseName'];
      if (exId is! String ||
          exId.trim().isEmpty ||
          exName is! String ||
          exName.trim().isEmpty) {
        throw BackupValidationException(
          'Catatan rekor #${j + 1} pada $label tidak lengkap.',
        );
      }
      final actualReps =
          rMap['actualReps'] == null
              ? 0
              : _parseIntStrict(
                rMap['actualReps'],
                'Nilai repetisi rekor pada $label tidak valid.',
              );
      final actualSeconds =
          rMap['actualSeconds'] == null
              ? 0
              : _parseIntStrict(
                rMap['actualSeconds'],
                'Nilai durasi rekor pada $label tidak valid.',
              );
      final isReps = rMap['isReps'] ?? false;
      final perSide = rMap['perSide'] ?? false;
      if (isReps is! bool || perSide is! bool) {
        throw BackupValidationException(
          'Format catatan rekor #${j + 1} pada $label tidak valid.',
        );
      }
      if (actualReps < 0 || actualSeconds < 0) {
        throw BackupValidationException(
          'Nilai catatan rekor #${j + 1} pada $label tidak boleh negatif.',
        );
      }
      records.add(
        ExerciseRecord(
          exerciseId: exId,
          exerciseName: exName,
          actualReps: actualReps,
          actualSeconds: actualSeconds,
          isReps: isReps,
          perSide: perSide,
        ),
      );
    }
  }

  // Migrasi otomatis ID program & kategori fokus dari skema v1/v2 ke v3.
  final migratedProgramId = migrateLegacyProgramId(programId);
  final parsedFocus =
      rawFocus == null ? null : BodyFocus.fromLegacyName(rawFocus as String);
  final inferredFocus =
      parsedFocus ??
      programById(migratedProgramId)?.focus ??
      (migratedProgramId.startsWith(CustomWorkout.programPrefix)
          ? BodyFocus.fullBody
          : null);

  return WorkoutSession(
    id: id,
    programId: migratedProgramId,
    programName: programName,
    startedAt: startedAt,
    durationSeconds: durationSeconds,
    calories: calories,
    exercisesDone: exercisesDone,
    focus: inferredFocus,
    effort: rawEffort == null ? null : Effort.values.asNameMap()[rawEffort],
    records: records,
  );
}

CustomWorkout _parseCustomWorkout(Object? raw, int index) {
  final label = 'latihan buatan #${index + 1}';
  if (raw is! Map) {
    throw BackupValidationException('Data $label tidak valid.');
  }
  final map = Map<String, dynamic>.from(raw);
  final id = map['id'];
  final name = map['name'];
  final rawItems = map['items'];
  if (id is! String ||
      id.trim().isEmpty ||
      name is! String ||
      name.trim().isEmpty ||
      rawItems is! List) {
    throw BackupValidationException('Data $label tidak lengkap.');
  }

  final items = <CustomItem>[];
  for (var j = 0; j < rawItems.length; j++) {
    final item = rawItems[j];
    if (item is! Map) {
      throw BackupValidationException('Gerakan #${j + 1} pada $label rusak.');
    }
    final iMap = Map<String, dynamic>.from(item);
    final exerciseId = iMap['exerciseId'];
    final amount = iMap['amount'];
    final isReps = iMap['isReps'];
    final perSide = iMap['perSide'] ?? false;
    if (exerciseId is! String ||
        exerciseId.trim().isEmpty ||
        amount is! int ||
        amount <= 0 ||
        isReps is! bool ||
        perSide is! bool) {
      throw BackupValidationException(
        'Gerakan #${j + 1} pada $label tidak valid.',
      );
    }
    items.add(
      CustomItem(
        exerciseId: exerciseId,
        amount: amount,
        isReps: isReps,
        perSide: perSide,
      ),
    );
  }

  final rounds =
      map['rounds'] == null
          ? 2
          : _parseIntStrict(map['rounds'], 'Jumlah putaran $label tidak valid.');
  final restSeconds =
      map['restSeconds'] == null
          ? 30
          : _parseIntStrict(
            map['restSeconds'],
            'Waktu istirahat $label tidak valid.',
          );
  final withWarmUp = map['withWarmUp'] ?? true;
  if (rounds < 1 || rounds > 10 || restSeconds < 0 || withWarmUp is! bool) {
    throw BackupValidationException('Pengaturan $label tidak valid.');
  }

  return CustomWorkout(
    id: id,
    name: name,
    items: items,
    rounds: rounds,
    restSeconds: restSeconds,
    withWarmUp: withWarmUp,
  );
}

TrainingPlan _parsePlan(Object raw) {
  if (raw is! Map) {
    throw const BackupValidationException('Data rencana latihan tidak valid.');
  }
  final map = Map<String, dynamic>.from(raw);
  final startedOn = _parseDateStrict(
    map['startedOn'],
    'Tanggal mulai rencana latihan tidak valid.',
  );
  final rawLevel = map['level'];
  if (rawLevel != null &&
      (rawLevel is! String || !Level.values.asNameMap().containsKey(rawLevel))) {
    throw const BackupValidationException(
      'Level pada rencana latihan tidak valid.',
    );
  }
  final rawSplit = map['splitStyle'];
  if (rawSplit != null &&
      (rawSplit is! String ||
          !SplitStyle.values.asNameMap().containsKey(rawSplit))) {
    throw const BackupValidationException(
      'Gaya split pada rencana latihan tidak valid.',
    );
  }
  final rawDays = map['trainingDays'];
  if (rawDays != null && rawDays is! List) {
    throw const BackupValidationException(
      'Daftar hari latihan pada rencana rusak.',
    );
  }
  if (rawDays is List) {
    for (final d in rawDays) {
      if (d is! int || d < DateTime.monday || d > DateTime.sunday) {
        throw const BackupValidationException(
          'Hari latihan pada rencana harus bernilai 1–7.',
        );
      }
    }
  }
  final rawMobility = map['offerRestDayMobility'];
  if (rawMobility != null && rawMobility is! bool) {
    throw const BackupValidationException(
      'Opsi mobilitas pada rencana latihan tidak valid.',
    );
  }
  return TrainingPlan.fromJson(
    map..['startedOn'] = startedOn.toIso8601String(),
  );
}

ReminderSettings _parseReminder(Object raw) {
  if (raw is! Map) {
    throw const BackupValidationException('Data pengingat latihan tidak valid.');
  }
  final map = Map<String, dynamic>.from(raw);
  final enabled = map['enabled'];
  final hour = map['hour'];
  final minute = map['minute'];
  final rawDays = map['weekdays'];
  if (enabled is! bool ||
      hour is! int ||
      hour < 0 ||
      hour > 23 ||
      minute is! int ||
      minute < 0 ||
      minute > 59 ||
      rawDays is! List) {
    throw const BackupValidationException(
      'Pengaturan jam atau hari pengingat tidak valid.',
    );
  }
  final weekdays = <int>{};
  for (final d in rawDays) {
    if (d is! int || d < DateTime.monday || d > DateTime.sunday) {
      throw const BackupValidationException(
        'Hari pengingat harus bernilai 1–7.',
      );
    }
    weekdays.add(d);
  }

  final streakEnabled = map['streakReminderEnabled'] ?? false;
  final streakHour = map['streakHour'] ?? 20;
  final streakMinute = map['streakMinute'] ?? 0;
  if (streakEnabled is! bool ||
      streakHour is! int ||
      streakHour < 0 ||
      streakHour > 23 ||
      streakMinute is! int ||
      streakMinute < 0 ||
      streakMinute > 59) {
    throw const BackupValidationException(
      'Pengaturan pengingat jaga streak tidak valid.',
    );
  }

  return ReminderSettings(
    enabled: enabled,
    hour: hour,
    minute: minute,
    weekdays: weekdays,
    streakReminderEnabled: streakEnabled,
    streakHour: streakHour,
    streakMinute: streakMinute,
  );
}

/// Memvalidasi dan mengurai teks JSON cadangan Workin (termasuk migrasi v1/v2).
///
/// Melempar [BackupValidationException] dengan pesan Bahasa Indonesia yang jelas
/// jika teks kosong, JSON rusak, bukan cadangan Workin, versi lebih baru, atau
/// struktur field tidak valid.
BackupPayload parseAndValidateBackupJson(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw const BackupValidationException(
      'Tempel teks JSON cadangan terlebih dahulu.',
    );
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(trimmed);
  } on FormatException {
    throw const BackupValidationException(
      'Format JSON tidak valid. Pastikan seluruh teks cadangan tersalin utuh.',
    );
  }

  if (decoded is! Map) {
    throw const BackupValidationException(
      'Struktur cadangan tidak valid: isi utama harus berupa objek JSON.',
    );
  }
  final root = Map<String, dynamic>.from(decoded);

  final appName = root['app'];
  if (appName != null) {
    if (appName is! String ||
        (appName != backupAppName && appName != 'home_workout')) {
      throw const BackupValidationException(
        'Cadangan ini bukan berasal dari aplikasi Workin.',
      );
    }
  } else if (!root.containsKey('schemaVersion') || !root.containsKey('data')) {
    throw const BackupValidationException(
      'Format cadangan tidak dikenali. Pastikan berasal dari ekspor Workin.',
    );
  }

  final rawVersion = root['schemaVersion'];
  if (rawVersion is! int || rawVersion < 1) {
    throw const BackupValidationException(
      'Versi skema cadangan tidak ditemukan atau tidak valid.',
    );
  }
  if (rawVersion > backupSchemaVersion) {
    throw BackupValidationException(
      'Versi cadangan (v$rawVersion) lebih baru dari versi aplikasi ini (v$backupSchemaVersion). '
      'Perbarui aplikasi terlebih dahulu.',
    );
  }

  final exportedAt =
      _parseOptionalDate(
        root['exportedAt'],
        'Tanggal ekspor cadangan tidak valid.',
      ) ??
      DateTime.now();

  final rawData = root['data'];
  if (rawData is! Map) {
    throw const BackupValidationException(
      'Bagian "data" pada cadangan tidak ditemukan atau rusak.',
    );
  }
  final data = Map<String, dynamic>.from(rawData);
  if (!data.keys.any(_knownDataKeys.contains)) {
    throw const BackupValidationException(
      'Isi cadangan kosong atau tidak dikenali.',
    );
  }

  // Profil dasar.
  double? weightKg;
  if (data['weightKg'] != null) {
    final parsed = _parseDoubleStrict(
      data['weightKg'],
      'Nilai berat badan pada cadangan tidak valid.',
    );
    if (parsed < 25 || parsed > 300) {
      throw const BackupValidationException(
        'Nilai berat badan pada cadangan harus antara 25–300 kg.',
      );
    }
    weightKg = parsed;
  }

  var weeklyTargetDays = 4;
  if (data['weeklyTargetDays'] != null) {
    final parsed = _parseIntStrict(
      data['weeklyTargetDays'],
      'Target hari mingguan pada cadangan tidak valid.',
    );
    if (parsed < 1 || parsed > 7) {
      throw const BackupValidationException(
        'Target hari mingguan pada cadangan harus antara 1–7 hari.',
      );
    }
    weeklyTargetDays = parsed;
  }

  var level = Level.pemula;
  if (data['level'] != null) {
    final rawLevel = data['level'];
    if (rawLevel is! String || !Level.values.asNameMap().containsKey(rawLevel)) {
      throw const BackupValidationException(
        'Level latihan pada cadangan tidak valid.',
      );
    }
    level = Level.values.asNameMap()[rawLevel]!;
  }

  var themeMode = ThemeMode.system;
  if (data['themeMode'] != null) {
    final rawTheme = data['themeMode'];
    if (rawTheme is! String ||
        !ThemeMode.values.asNameMap().containsKey(rawTheme)) {
      throw const BackupValidationException(
        'Mode tampilan pada cadangan tidak valid.',
      );
    }
    themeMode = ThemeMode.values.asNameMap()[rawTheme]!;
  }

  var voiceEnabled = true;
  if (data['voiceEnabled'] != null) {
    final rawVoice = data['voiceEnabled'];
    if (rawVoice is! bool) {
      throw const BackupValidationException(
        'Pengaturan panduan suara pada cadangan tidak valid.',
      );
    }
    voiceEnabled = rawVoice;
  }

  final levelChangedAt = _parseOptionalDate(
    data['levelChangedAt'],
    'Tanggal perubahan level pada cadangan tidak valid.',
  );
  final adviceDismissedAt = _parseOptionalDate(
    data['adviceDismissedAt'],
    'Tanggal penutupan saran level pada cadangan tidak valid.',
  );

  // Rencana latihan & pengingat.
  final plan = data['plan'] == null ? null : _parsePlan(data['plan']!);
  final reminder =
      data['reminder'] == null ? null : _parseReminder(data['reminder']!);

  // Sesi latihan (dengan migrasi otomatis v1/v2).
  final sessions = <WorkoutSession>[];
  final rawSessions = data['sessions'];
  if (rawSessions != null) {
    if (rawSessions is! List) {
      throw const BackupValidationException(
        'Daftar riwayat sesi pada cadangan rusak.',
      );
    }
    for (var i = 0; i < rawSessions.length; i++) {
      sessions.add(_parseAndMigrateSession(rawSessions[i], i));
    }
    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  // Latihan buatan.
  final customWorkouts = <CustomWorkout>[];
  final rawCustom = data['customWorkouts'];
  if (rawCustom != null) {
    if (rawCustom is! List) {
      throw const BackupValidationException(
        'Daftar latihan buatan pada cadangan rusak.',
      );
    }
    for (var i = 0; i < rawCustom.length; i++) {
      customWorkouts.add(_parseCustomWorkout(rawCustom[i], i));
    }
  }

  // Log berat badan.
  final weightByDay = <DateTime, WeightEntry>{};
  final rawWeightLog = data['weightLog'];
  if (rawWeightLog != null) {
    if (rawWeightLog is! List) {
      throw const BackupValidationException(
        'Daftar catatan berat badan pada cadangan rusak.',
      );
    }
    for (var i = 0; i < rawWeightLog.length; i++) {
      final entry = rawWeightLog[i];
      if (entry is! Map) {
        throw BackupValidationException(
          'Data catatan berat #${i + 1} rusak.',
        );
      }
      final wMap = Map<String, dynamic>.from(entry);
      final date = startOfDay(
        _parseDateStrict(
          wMap['date'],
          'Tanggal catatan berat #${i + 1} tidak valid.',
        ),
      );
      final kg = _parseDoubleStrict(
        wMap['kg'],
        'Nilai berat pada catatan #${i + 1} tidak valid.',
      );
      if (kg < 25 || kg > 300) {
        throw BackupValidationException(
          'Nilai berat pada catatan #${i + 1} harus antara 25–300 kg.',
        );
      }
      weightByDay[date] = WeightEntry(date, kg);
    }
  }
  final weightLog = weightByDay.values.toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  if (weightLog.isEmpty && weightKg != null) {
    weightLog.add(WeightEntry(startOfDay(exportedAt), weightKg));
  }

  return BackupPayload(
    schemaVersion: rawVersion,
    exportedAt: exportedAt,
    weightKg: weightKg,
    weeklyTargetDays: weeklyTargetDays,
    level: level,
    themeMode: themeMode,
    voiceEnabled: voiceEnabled,
    levelChangedAt: levelChangedAt,
    adviceDismissedAt: adviceDismissedAt,
    plan: plan,
    sessions: List.unmodifiable(sessions),
    customWorkouts: List.unmodifiable(customWorkouts),
    reminder: reminder,
    weightLog: List.unmodifiable(weightLog),
  );
}

/// Antarmuka berbagi teks cadangan JSON ke OS (dipisah agar mudah diuji).
abstract class BackupSharer {
  Future<bool> shareJson({
    required String jsonContent,
    required String subject,
  });
}

/// Implementasi Android ringan berbasis [MethodChannel] (`ACTION_SEND`).
class MethodChannelBackupSharer implements BackupSharer {
  const MethodChannelBackupSharer();

  static const channelName = 'com.homeworkout.home_workout/backup';
  static const _channel = MethodChannel(channelName);

  @override
  Future<bool> shareJson({
    required String jsonContent,
    required String subject,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('shareBackup', {
        'content': jsonContent,
        'subject': subject,
      });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
