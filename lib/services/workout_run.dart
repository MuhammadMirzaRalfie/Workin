import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../models/workout_session.dart';
import 'calories.dart';

enum PhaseKind { ready, exercise, rest, sideSwitch }

/// Sisi aktif pada gerakan unilateral berwaktu.
enum ExerciseSide {
  none(''),
  left('Sisi kiri'),
  right('Sisi kanan');

  const ExerciseSide(this.label);

  final String label;
}

class WorkoutPhase {
  const WorkoutPhase(
    this.kind,
    this.seconds, {
    this.step,
    this.number = 0,
    this.side = ExerciseSide.none,
    this.roundNumber = 0,
    this.totalRounds = 0,
    this.isTabata = false,
    this.isEmom = false,
    this.isEmomRest = false,
  });

  final PhaseKind kind;
  final int seconds;
  final WorkoutStep? step;

  /// Nomor urut gerakan inti (mulai dari 1), 0 untuk fase lainnya.
  final int number;

  /// Sisi aktif untuk gerakan unilateral berwaktu.
  final ExerciseSide side;

  /// Nomor ronde Tabata atau menit EMOM (mulai dari 1), 0 untuk format standar.
  final int roundNumber;

  /// Total ronde Tabata atau total menit EMOM, 0 untuk format standar.
  final int totalRounds;

  /// Fase ini bagian dari interval Tabata (20 dtk kerja / 10 dtk istirahat).
  final bool isTabata;

  /// Fase kerja dalam satu menit EMOM (siklus 60 detik).
  final bool isEmom;

  /// Fase istirahat otomatis di sisa detik menit EMOM.
  final bool isEmomRest;

  /// Gerakan repetisi tidak punya hitung mundur di mode standar; selesai lewat
  /// [WorkoutRun.completeReps]. Pada mode EMOM, hitung mundur 60 detik tetap berjalan.
  bool get isReps => step?.isReps ?? false;

  bool get isMain => step?.kind == StepKind.main;

  WorkoutPhase withStep(WorkoutStep updatedStep) => WorkoutPhase(
    kind,
    seconds,
    step: updatedStep,
    number: number,
    side: side,
    roundNumber: roundNumber,
    totalRounds: totalRounds,
    isTabata: isTabata,
    isEmom: isEmom,
    isEmomRest: isEmomRest,
  );
}

/// Logika timer latihan tanpa ketergantungan UI, supaya mudah dites.
///
/// Mendukung mode standar, Tabata (20 dtk kerja / 10 dtk istirahat), EMOM
/// (siklus 60 dtk per menit dengan sisa detik menjadi istirahat otomatis),
/// pembagian otomatis gerakan unilateral berwaktu (Kiri → transisi 5 dtk → Kanan),
/// ganti variasi progresi tanpa mereset timer, penyesuaian `+/-`, serta
/// pencatatan [ExerciseRecord] untuk deteksi Personal Record (PR).
class WorkoutRun {
  WorkoutRun(
    this.program, {
    required this.weightKg,
    int readySeconds = 5,
    int sideSwitchSeconds = defaultSideSwitchSeconds,
    Exercise? Function(String id) exerciseLookup = exerciseById,
  }) : _exerciseLookup = exerciseLookup,
       phases = _buildPhases(program, readySeconds, sideSwitchSeconds) {
    _initCurrentPhase();
  }

  static const tabataWorkSeconds = 20;
  static const tabataRestSeconds = 10;
  static const emomMinuteSeconds = 60;
  static const defaultSideSwitchSeconds = 5;

  final WorkoutProgram program;
  final double weightKg;
  final Exercise? Function(String id) _exerciseLookup;
  final List<WorkoutPhase> phases;

  int phaseIndex = 0;
  late int remaining;
  int _currentPhaseSeconds = 0;
  int _currentReps = 0;
  int elapsedSeconds = 0;
  double calories = 0;
  int exercisesDone = 0;
  int _spentInPhase = 0;

  final List<ExerciseRecord> _records = [];

  // Akumulator sisi kiri untuk gerakan unilateral berwaktu agar gerakan
  // dicatat satu kali (total durasi kiri + kanan) setelah sisi kanan selesai.
  int _pendingUnilateralNumber = -1;
  int _pendingUnilateralSeconds = 0;
  int _pendingUnilateralPlannedSeconds = 0;

  /// Detik yang sudah berjalan di fase saat ini.
  int get spentInPhase => _spentInPhase;

  /// Total durasi fase saat ini (termasuk penyesuaian `+/-` atau perpanjangan istirahat).
  int get currentPhaseSeconds => _currentPhaseSeconds;

  /// Nilai aktual saat ini: jumlah repetisi untuk gerakan repetisi, atau target
  /// durasi fase (detik) untuk gerakan berwaktu.
  int get currentValue {
    if (isFinished || current.kind != PhaseKind.exercise) return 0;
    return current.isReps ? _currentReps : _currentPhaseSeconds;
  }

  /// Daftar rekap gerakan inti yang selesai selama sesi ini.
  List<ExerciseRecord> get records => List.unmodifiable(_records);

  /// Variasi lebih ringan yang tersedia untuk gerakan aktif saat ini.
  Exercise? get easierExercise {
    if (isFinished || current.kind != PhaseKind.exercise || !current.isMain) {
      return null;
    }
    final id = current.step?.exercise.easierId;
    return id == null ? null : _exerciseLookup(id);
  }

  /// Variasi lebih berat yang tersedia untuk gerakan aktif saat ini.
  Exercise? get harderExercise {
    if (isFinished || current.kind != PhaseKind.exercise || !current.isMain) {
      return null;
    }
    final id = current.step?.exercise.harderId;
    return id == null ? null : _exerciseLookup(id);
  }

  bool get canStepEasier => easierExercise != null;
  bool get canStepHarder => harderExercise != null;

  static List<WorkoutPhase> _buildPhases(
    WorkoutProgram p,
    int readySeconds,
    int sideSwitchSeconds,
  ) {
    final phases = <WorkoutPhase>[
      if (readySeconds > 0) WorkoutPhase(PhaseKind.ready, readySeconds),
    ];

    void addStep(
      WorkoutStep step, {
      int number = 0,
      int roundNumber = 0,
      int totalRounds = 0,
      bool isTabata = false,
      bool isEmom = false,
    }) {
      final duration =
          isEmom
              ? emomMinuteSeconds
              : isTabata && !step.isReps
              ? tabataWorkSeconds
              : step.seconds;

      if (step.unilateralTimed && duration >= 2 && !isEmom) {
        final leftSeconds = duration ~/ 2;
        final rightSeconds = duration - leftSeconds;
        phases.add(
          WorkoutPhase(
            PhaseKind.exercise,
            leftSeconds,
            step: step,
            number: number,
            side: ExerciseSide.left,
            roundNumber: roundNumber,
            totalRounds: totalRounds,
            isTabata: isTabata,
          ),
        );
        if (sideSwitchSeconds > 0) {
          phases.add(
            WorkoutPhase(
              PhaseKind.sideSwitch,
              sideSwitchSeconds,
              step: step,
              number: number,
              side: ExerciseSide.right,
              roundNumber: roundNumber,
              totalRounds: totalRounds,
              isTabata: isTabata,
            ),
          );
        }
        phases.add(
          WorkoutPhase(
            PhaseKind.exercise,
            rightSeconds,
            step: step,
            number: number,
            side: ExerciseSide.right,
            roundNumber: roundNumber,
            totalRounds: totalRounds,
            isTabata: isTabata,
          ),
        );
        return;
      }

      phases.add(
        WorkoutPhase(
          PhaseKind.exercise,
          duration,
          step: step,
          number: number,
          roundNumber: roundNumber,
          totalRounds: totalRounds,
          isTabata: isTabata,
          isEmom: isEmom,
        ),
      );
    }

    for (final step in p.warmUp) {
      addStep(step);
    }

    final totalMain = p.exerciseCount;
    var number = 0;
    var first = true;
    for (var r = 0; r < p.rounds; r++) {
      for (final step in p.steps) {
        final isMain = step.kind == StepKind.main;
        final isTabata = p.format == WorkoutFormat.tabata && isMain;
        final isEmom = p.format == WorkoutFormat.emom && isMain;

        if (!first) {
          if (p.format == WorkoutFormat.tabata) {
            phases.add(
              WorkoutPhase(
                PhaseKind.rest,
                tabataRestSeconds,
                roundNumber: number,
                totalRounds: totalMain,
                isTabata: true,
              ),
            );
          } else if (p.format != WorkoutFormat.emom && p.restSeconds > 0) {
            phases.add(WorkoutPhase(PhaseKind.rest, p.restSeconds));
          }
        }
        first = false;
        final stepNumber = isMain ? ++number : 0;
        addStep(
          step,
          number: stepNumber,
          roundNumber: (isTabata || isEmom) ? stepNumber : 0,
          totalRounds: (isTabata || isEmom) ? totalMain : 0,
          isTabata: isTabata,
          isEmom: isEmom,
        );
      }
    }

    for (final step in p.coolDown) {
      addStep(step);
    }
    return phases;
  }

  void _initCurrentPhase() {
    if (isFinished) {
      remaining = 0;
      _currentPhaseSeconds = 0;
      _currentReps = 0;
      return;
    }
    remaining = current.seconds;
    _currentPhaseSeconds = current.seconds;
    _currentReps = current.step?.reps ?? 0;
  }

  bool get isFinished => phaseIndex >= phases.length;

  WorkoutPhase get current => phases[phaseIndex];

  /// Gerakan berikutnya setelah fase saat ini (null jika sudah terakhir).
  WorkoutStep? get upcomingStep {
    for (var i = phaseIndex + 1; i < phases.length; i++) {
      if (phases[i].kind == PhaseKind.exercise) return phases[i].step;
    }
    return null;
  }

  double get progress => isFinished ? 1 : phaseIndex / phases.length;

  void tick() {
    if (isFinished) return;
    final phase = current;
    if (phase.kind != PhaseKind.ready) elapsedSeconds++;
    if (phase.kind == PhaseKind.exercise) {
      calories += caloriesBurned(
        met: phase.step!.exercise.met,
        weightKg: weightKg,
        seconds: 1,
      );
    }
    _spentInPhase++;
    if (phase.isReps && !phase.isEmom) return;
    remaining--;
    if (remaining <= 0) _advance(done: true);
  }

  /// Pengguna menyelesaikan semua repetisi pada fase aktif.
  ///
  /// Pada mode EMOM, sisa detik di menit tersebut otomatis menjadi fase istirahat.
  void completeReps() {
    if (isFinished || current.kind != PhaseKind.exercise || !current.isReps) {
      return;
    }
    if (current.isEmom) {
      completeEmomWork();
      return;
    }
    _advance(done: true);
  }

  /// Menandai pekerjaan menit EMOM selesai lebih awal; sisa detik dalam siklus
  /// 60 detik otomatis menjadi fase istirahat hingga menit berikutnya dimulai.
  void completeEmomWork() {
    if (isFinished || current.kind != PhaseKind.exercise || !current.isEmom) {
      return;
    }
    final phase = current;
    _recordCompletion(done: true);
    final leftover = remaining;
    if (leftover > 0) {
      phases.insert(
        phaseIndex + 1,
        WorkoutPhase(
          PhaseKind.rest,
          leftover,
          roundNumber: phase.roundNumber,
          totalRounds: phase.totalRounds,
          isEmomRest: true,
        ),
      );
    }
    phaseIndex++;
    _spentInPhase = 0;
    _initCurrentPhase();
  }

  /// Lewati fase saat ini. Gerakan berbasis waktu tetap dihitung selesai
  /// jika dikerjakan minimal separuh waktunya.
  void skip() {
    if (isFinished) return;
    final phase = current;
    final halfDone =
        phase.kind == PhaseKind.exercise &&
        !phase.isReps &&
        _currentPhaseSeconds > 0 &&
        _spentInPhase * 2 >= _currentPhaseSeconds;
    _advance(done: halfDone);
  }

  void extendRest(int seconds) {
    if (!isFinished && current.kind == PhaseKind.rest) {
      remaining += seconds;
      _currentPhaseSeconds += seconds;
    }
  }

  /// Menggeser nilai target aktual fase gerakan aktif:
  /// - Gerakan repetisi: menggeser jumlah repetisi (min. 1), mis. `+1` / `-1`.
  /// - Gerakan berwaktu: menggeser sisa waktu & total durasi fase (min. sisa 1 dtk),
  ///   mis. `+5` / `-5`.
  void adjustCurrentValue(int delta) {
    if (isFinished || current.kind != PhaseKind.exercise || delta == 0) return;
    if (current.isReps) {
      _currentReps = (_currentReps + delta).clamp(1, 999);
    } else {
      remaining = (remaining + delta).clamp(1, 3600);
      _currentPhaseSeconds = _spentInPhase + remaining;
    }
  }

  /// Mengganti gerakan pada langkah aktif tanpa mereset timer atau progres fase.
  ///
  /// Jika gerakan aktif adalah sisi kiri unilateral, pasangan transisi dan sisi
  /// kanannya ikut diperbarui. Jika [applyToRemainingRounds] bernilai `true`
  /// (default), langkah identik pada ronde tersisa juga ikut diganti agar
  /// pengguna tidak perlu mengganti ulang di ronde berikutnya.
  Exercise? swapCurrentExercise(
    Exercise replacement, {
    bool applyToRemainingRounds = true,
  }) {
    if (isFinished || current.kind != PhaseKind.exercise) return null;
    final oldStep = current.step;
    if (oldStep == null) return null;
    final oldId = oldStep.exercise.id;
    final targetNumber = current.number;

    phases[phaseIndex] = current.withStep(
      _replaceStepExercise(oldStep, replacement),
    );

    for (var i = phaseIndex + 1; i < phases.length; i++) {
      final p = phases[i];
      final pStep = p.step;
      if (pStep == null) continue;
      final sameUnilateralPair = targetNumber > 0 && p.number == targetNumber;
      final sameFutureExercise =
          applyToRemainingRounds &&
          pStep.exercise.id == oldId &&
          pStep.kind == oldStep.kind;
      if (sameUnilateralPair || sameFutureExercise) {
        phases[i] = p.withStep(_replaceStepExercise(pStep, replacement));
      }
    }
    return replacement;
  }

  /// Turun satu tingkat pada tangga progresi (`easierId`) tanpa menghentikan sesi.
  Exercise? stepEasier({bool applyToRemainingRounds = true}) {
    final target = easierExercise;
    if (target == null) return null;
    return swapCurrentExercise(
      target,
      applyToRemainingRounds: applyToRemainingRounds,
    );
  }

  /// Naik satu tingkat pada tangga progresi (`harderId`) tanpa menghentikan sesi.
  Exercise? stepHarder({bool applyToRemainingRounds = true}) {
    final target = harderExercise;
    if (target == null) return null;
    return swapCurrentExercise(
      target,
      applyToRemainingRounds: applyToRemainingRounds,
    );
  }

  static WorkoutStep _replaceStepExercise(
    WorkoutStep step,
    Exercise replacement,
  ) {
    if (step.isReps) {
      return WorkoutStep.reps(
        replacement,
        step.reps!,
        perSide: step.perSide,
        kind: step.kind,
      );
    }
    return WorkoutStep(
      replacement,
      step.seconds,
      perSide: step.perSide,
      kind: step.kind,
    );
  }

  void _recordCompletion({required bool done}) {
    final phase = current;
    if (phase.kind != PhaseKind.exercise || !phase.isMain) return;
    final step = phase.step;
    if (step == null) return;

    if (phase.side == ExerciseSide.left) {
      _pendingUnilateralNumber = phase.number;
      _pendingUnilateralSeconds = _spentInPhase;
      _pendingUnilateralPlannedSeconds = _currentPhaseSeconds;
      return;
    }

    if (phase.side == ExerciseSide.right) {
      final hasLeft = _pendingUnilateralNumber == phase.number;
      final leftSpent = hasLeft ? _pendingUnilateralSeconds : 0;
      final leftPlanned = hasLeft ? _pendingUnilateralPlannedSeconds : phase.seconds;
      _pendingUnilateralNumber = -1;
      _pendingUnilateralSeconds = 0;
      _pendingUnilateralPlannedSeconds = 0;

      final totalSpent = leftSpent + _spentInPhase;
      final totalPlanned = leftPlanned + _currentPhaseSeconds;
      final completed =
          done || (totalPlanned > 0 && totalSpent * 2 >= totalPlanned);
      if (completed) {
        exercisesDone++;
        if (totalSpent > 0) {
          _records.add(
            ExerciseRecord(
              exerciseId: step.exercise.id,
              exerciseName: step.exercise.name,
              actualReps: 0,
              actualSeconds: totalSpent,
              isReps: false,
              perSide: true,
            ),
          );
        }
      }
      return;
    }

    if (!done) return;
    exercisesDone++;
    if (phase.isReps) {
      _records.add(
        ExerciseRecord(
          exerciseId: step.exercise.id,
          exerciseName: step.exercise.name,
          actualReps: _currentReps,
          actualSeconds: _spentInPhase,
          isReps: true,
          perSide: step.perSide,
        ),
      );
    } else if (_spentInPhase > 0) {
      _records.add(
        ExerciseRecord(
          exerciseId: step.exercise.id,
          exerciseName: step.exercise.name,
          actualReps: 0,
          actualSeconds: _spentInPhase,
          isReps: false,
          perSide: step.perSide,
        ),
      );
    }
  }

  void _advance({required bool done}) {
    _recordCompletion(done: done);
    phaseIndex++;
    _spentInPhase = 0;
    _initCurrentPhase();
  }
}
