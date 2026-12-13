import 'exercise.dart';

/// Penilaian pengguna setelah latihan, dasar saran naik/turun level.
enum Effort {
  ringan('Terlalu ringan'),
  pas('Pas'),
  berat('Terlalu berat');

  const Effort(this.label);

  final String label;
}

/// Catatan pencapaian aktual satu gerakan inti dalam sebuah sesi.
class ExerciseRecord {
  const ExerciseRecord({
    required this.exerciseId,
    required this.exerciseName,
    this.actualReps = 0,
    this.actualSeconds = 0,
    required this.isReps,
    this.perSide = false,
  });

  final String exerciseId;
  final String exerciseName;
  final int actualReps;
  final int actualSeconds;
  final bool isReps;
  final bool perSide;

  /// Nilai pencapaian utama: repetisi untuk gerakan repetisi, detik untuk berwaktu.
  int get value => isReps ? actualReps : actualSeconds;

  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'exerciseName': exerciseName,
    'actualReps': actualReps,
    'actualSeconds': actualSeconds,
    'isReps': isReps,
    'perSide': perSide,
  };

  factory ExerciseRecord.fromJson(Map<String, dynamic> json) => ExerciseRecord(
    exerciseId: json['exerciseId'] as String,
    exerciseName: json['exerciseName'] as String,
    actualReps: json['actualReps'] as int? ?? 0,
    actualSeconds: json['actualSeconds'] as int? ?? 0,
    isReps: json['isReps'] as bool? ?? false,
    perSide: json['perSide'] as bool? ?? false,
  );
}

/// Satu sesi latihan yang sudah selesai (atau diakhiri lebih awal).
class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.programId,
    required this.programName,
    required this.startedAt,
    required this.durationSeconds,
    required this.calories,
    required this.exercisesDone,
    this.focus,
    this.effort,
    this.records = const [],
  });

  final String id;
  final String programId;
  final String programName;
  final DateTime startedAt;
  final int durationSeconds;
  final double calories;
  final int exercisesDone;

  /// Kategori otot program saat sesi dicatat (opsional untuk data lama).
  final BodyFocus? focus;

  /// null jika belum dinilai.
  final Effort? effort;

  /// Rekap pencapaian aktual per gerakan inti yang diselesaikan pada sesi ini.
  final List<ExerciseRecord> records;

  WorkoutSession withEffort(Effort? effort) => WorkoutSession(
    id: id,
    programId: programId,
    programName: programName,
    startedAt: startedAt,
    durationSeconds: durationSeconds,
    calories: calories,
    exercisesDone: exercisesDone,
    focus: focus,
    effort: effort,
    records: records,
  );

  WorkoutSession copyWith({
    String? programId,
    String? programName,
    BodyFocus? focus,
    Effort? effort,
    List<ExerciseRecord>? records,
  }) => WorkoutSession(
    id: id,
    programId: programId ?? this.programId,
    programName: programName ?? this.programName,
    startedAt: startedAt,
    durationSeconds: durationSeconds,
    calories: calories,
    exercisesDone: exercisesDone,
    focus: focus ?? this.focus,
    effort: effort ?? this.effort,
    records: records ?? this.records,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'programId': programId,
    'programName': programName,
    'startedAt': startedAt.toIso8601String(),
    'durationSeconds': durationSeconds,
    'calories': calories,
    'exercisesDone': exercisesDone,
    if (focus != null) 'focus': focus!.name,
    if (effort != null) 'effort': effort!.name,
    if (records.isNotEmpty)
      'records': [for (final r in records) r.toJson()],
  };

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final rawFocus = json['focus'] as String?;
    final rawRecords = json['records'] as List<dynamic>?;
    return WorkoutSession(
      id: json['id'] as String,
      programId: json['programId'] as String,
      programName: json['programName'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      durationSeconds: json['durationSeconds'] as int,
      calories: (json['calories'] as num).toDouble(),
      exercisesDone: json['exercisesDone'] as int? ?? 0,
      focus: rawFocus == null ? null : BodyFocus.fromLegacyName(rawFocus),
      effort: Effort.values.asNameMap()[json['effort']],
      records:
          rawRecords == null
              ? const []
              : [
                for (final r in rawRecords)
                  ExerciseRecord.fromJson(r as Map<String, dynamic>),
              ],
    );
  }
}
