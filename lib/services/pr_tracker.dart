import '../models/workout_session.dart';

/// Format nilai pencapaian (repetisi atau detik) dengan satuan menyatu.
///
/// Contoh: `"×12"`, `"×10/sisi"`, `"45 dtk"`, `"20 dtk/sisi"`, `"2 mnt"`.
String formatRecordValue(
  int value, {
  required bool isReps,
  bool perSide = false,
}) {
  if (isReps) return '×$value${perSide ? '/sisi' : ''}';
  if (perSide) {
    if (value >= 2 && value.isEven) {
      final half = value ~/ 2;
      if (half % 60 == 0) return '${half ~/ 60} mnt/sisi';
      return '$half dtk/sisi';
    }
    return '$value dtk';
  }
  if (value > 0 && value % 60 == 0) return '${value ~/ 60} mnt';
  return '$value dtk';
}

/// Rekor terbaik sepanjang masa untuk satu gerakan.
class ExercisePr {
  const ExercisePr({
    required this.exerciseId,
    required this.exerciseName,
    required this.bestValue,
    required this.isReps,
    required this.perSide,
    required this.achievedAt,
  });

  final String exerciseId;
  final String exerciseName;

  /// Repetisi terbanyak (jika [isReps]) atau durasi terlama dalam detik.
  final int bestValue;
  final bool isReps;
  final bool perSide;
  final DateTime achievedAt;

  String get formattedValue =>
      formatRecordValue(bestValue, isReps: isReps, perSide: perSide);
}

/// Personal Record (PR) baru yang dicapai dalam satu sesi latihan.
class NewPersonalRecord {
  const NewPersonalRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.newValue,
    required this.previousBest,
    required this.isReps,
    required this.perSide,
  });

  final String exerciseId;
  final String exerciseName;
  final int newValue;

  /// Rekor terbaik sebelumnya; `null` jika gerakan ini baru pertama kali dicatat.
  final int? previousBest;
  final bool isReps;
  final bool perSide;

  bool get isFirstRecord => previousBest == null;

  int? get improvement =>
      previousBest == null ? null : newValue - previousBest!;

  String get formattedNewValue =>
      formatRecordValue(newValue, isReps: isReps, perSide: perSide);

  String? get formattedPreviousBest =>
      previousBest == null
          ? null
          : formatRecordValue(
            previousBest!,
            isReps: isReps,
            perSide: perSide,
          );
}

/// Menghitung rekor terbaik sepanjang masa per `exerciseId` dari seluruh [sessions].
///
/// Mengembalikan peta `exerciseId -> ExercisePr` yang dapat dipakai di ringkasan
/// maupun halaman progres (Fase 5).
Map<String, ExercisePr> computeBestPrs(List<WorkoutSession> sessions) {
  final best = <String, ExercisePr>{};
  // Urutkan dari sesi terlama agar nilai seri menyimpan tanggal tercapai pertama.
  final chronological = [...sessions]
    ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

  for (final session in chronological) {
    for (final record in session.records) {
      final value = record.value;
      if (value <= 0) continue;
      final existing = best[record.exerciseId];
      if (existing == null || value > existing.bestValue) {
        best[record.exerciseId] = ExercisePr(
          exerciseId: record.exerciseId,
          exerciseName: record.exerciseName,
          bestValue: value,
          isReps: record.isReps,
          perSide: record.perSide,
          achievedAt: session.startedAt,
        );
      }
    }
  }
  return best;
}

/// Mendeteksi daftar PR baru dari sesi [current] dibandingkan riwayat [previous].
///
/// Sesi dengan `id` sama dengan [current] otomatis dikecualikan dari [previous].
/// Jika satu gerakan dikerjakan beberapa ronde di [current], hanya nilai tertinggi
/// dalam sesi tersebut yang dievaluasi (maksimal 1 PR per `exerciseId`).
List<NewPersonalRecord> detectNewPrs(
  WorkoutSession current,
  List<WorkoutSession> previous,
) {
  if (current.records.isEmpty) return const [];

  // Rekor terbaik per (exerciseId, isReps) dari riwayat sebelumnya.
  final priorBest = <(String, bool), int>{};
  for (final session in previous) {
    if (session.id == current.id) continue;
    for (final record in session.records) {
      final value = record.value;
      if (value <= 0) continue;
      final key = (record.exerciseId, record.isReps);
      final prev = priorBest[key];
      if (prev == null || value > prev) {
        priorBest[key] = value;
      }
    }
  }

  // Ambil nilai tertinggi per gerakan di sesi saat ini, jaga urutan kemunculan.
  final currentBest = <String, ExerciseRecord>{};
  final order = <String>[];
  for (final record in current.records) {
    if (record.value <= 0) continue;
    final existing = currentBest[record.exerciseId];
    if (existing == null) {
      order.add(record.exerciseId);
      currentBest[record.exerciseId] = record;
    } else if (record.isReps == existing.isReps &&
        record.value > existing.value) {
      currentBest[record.exerciseId] = record;
    }
  }

  final newPrs = <NewPersonalRecord>[];
  for (final id in order) {
    final record = currentBest[id]!;
    final prev = priorBest[(record.exerciseId, record.isReps)];
    if (prev == null || record.value > prev) {
      newPrs.add(
        NewPersonalRecord(
          exerciseId: record.exerciseId,
          exerciseName: record.exerciseName,
          newValue: record.value,
          previousBest: prev,
          isReps: record.isReps,
          perSide: record.perSide,
        ),
      );
    }
  }
  return newPrs;
}
