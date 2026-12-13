import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/data/workout_library.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/workout_session.dart';
import 'package:home_workout/screens/workout_player_screen.dart';
import 'package:home_workout/screens/workout_summary_screen.dart';
import 'package:home_workout/services/pr_tracker.dart';
import 'package:home_workout/services/voice_coach.dart';
import 'package:home_workout/services/workout_run.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'v2_widget_test.dart' show RecordingSpeaker;
import 'widget_test.dart' show settle, usePhoneScreen;

const _source = WorkoutSource(
  origin: 'Tes Fase 3',
  citation: '-',
  summary: '-',
  schedule: '-',
);

WorkoutSession _sessionWithRecords(
  String id,
  DateTime at,
  List<ExerciseRecord> records,
) => WorkoutSession(
  id: id,
  programId: 'push_menengah',
  programName: 'Dorong Menengah',
  startedAt: at,
  durationSeconds: 600,
  calories: 65,
  exercisesDone: records.length,
  focus: BodyFocus.push,
  records: records,
);

Future<AppState> _makeState({
  Speaker speaker = const SilentSpeaker(),
}) async {
  SharedPreferences.setMockInitialValues({'weightKg': 70.0});
  return AppState(
    await SharedPreferences.getInstance(),
    clock: () => DateTime(2026, 10, 22, 9),
    speaker: speaker,
  );
}

void main() {
  group('ExerciseRecord & backward compatibility WorkoutSession', () {
    test('sesi lama tanpa field records tetap terbaca aman sebagai list kosong', () {
      final legacy = WorkoutSession.fromJson({
        'id': 'old_1',
        'programId': 'push_pemula',
        'programName': 'Dorong Pemula',
        'startedAt': '2026-10-10T07:00:00.000',
        'durationSeconds': 480,
        'calories': 42.0,
        'exercisesDone': 6,
      });
      expect(legacy.records, isEmpty);
      expect(legacy.toJson().containsKey('records'), isFalse);
    });

    test('records tersimpan bolak-balik JSON dan ikut terjaga di withEffort/copyWith', () {
      final session = _sessionWithRecords(
        's1',
        DateTime(2026, 10, 22, 8),
        const [
          ExerciseRecord(
            exerciseId: 'push_up',
            exerciseName: 'Push-up',
            actualReps: 14,
            actualSeconds: 38,
            isReps: true,
          ),
          ExerciseRecord(
            exerciseId: 'plank',
            exerciseName: 'Plank',
            actualSeconds: 45,
            isReps: false,
          ),
        ],
      );

      final restored = WorkoutSession.fromJson(session.toJson());
      expect(restored.records, hasLength(2));
      expect(restored.records[0].exerciseId, 'push_up');
      expect(restored.records[0].actualReps, 14);
      expect(restored.records[0].value, 14);
      expect(restored.records[1].exerciseId, 'plank');
      expect(restored.records[1].actualSeconds, 45);
      expect(restored.records[1].value, 45);

      final rated = restored.withEffort(Effort.pas);
      expect(rated.records, hasLength(2));
      expect(rated.effort, Effort.pas);
    });
  });

  group('pr_tracker.dart', () {
    test('computeBestPrs menghitung rekor terbaik sepanjang masa untuk reps dan waktu', () {
      final sessions = [
        _sessionWithRecords('s1', DateTime(2026, 10, 10), const [
          ExerciseRecord(
            exerciseId: 'push_up',
            exerciseName: 'Push-up',
            actualReps: 10,
            isReps: true,
          ),
          ExerciseRecord(
            exerciseId: 'plank',
            exerciseName: 'Plank',
            actualSeconds: 35,
            isReps: false,
          ),
        ]),
        _sessionWithRecords('s2', DateTime(2026, 10, 15), const [
          ExerciseRecord(
            exerciseId: 'push_up',
            exerciseName: 'Push-up',
            actualReps: 15,
            isReps: true,
          ),
          ExerciseRecord(
            exerciseId: 'plank',
            exerciseName: 'Plank',
            actualSeconds: 30,
            isReps: false,
          ),
          ExerciseRecord(
            exerciseId: 'side_plank',
            exerciseName: 'Side Plank',
            actualSeconds: 40,
            isReps: false,
            perSide: true,
          ),
        ]),
      ];

      final best = computeBestPrs(sessions);
      expect(best['push_up']!.bestValue, 15);
      expect(best['push_up']!.achievedAt, DateTime(2026, 10, 15));
      expect(best['push_up']!.formattedValue, '×15');

      expect(best['plank']!.bestValue, 35);
      expect(best['plank']!.achievedAt, DateTime(2026, 10, 10));
      expect(best['plank']!.formattedValue, '35 dtk');

      expect(best['side_plank']!.bestValue, 40);
      expect(best['side_plank']!.formattedValue, '20 dtk/sisi');
    });

    test('detectNewPrs mendeteksi PR baru, rekor pertama, deduplikasi ronde, dan mengabaikan sesi sendiri', () {
      final previous = [
        _sessionWithRecords('prev1', DateTime(2026, 10, 10), const [
          ExerciseRecord(
            exerciseId: 'push_up',
            exerciseName: 'Push-up',
            actualReps: 10,
            isReps: true,
          ),
          ExerciseRecord(
            exerciseId: 'squat',
            exerciseName: 'Squat',
            actualReps: 20,
            isReps: true,
          ),
          ExerciseRecord(
            exerciseId: 'plank',
            exerciseName: 'Plank',
            actualSeconds: 30,
            isReps: false,
          ),
        ]),
      ];

      final current = _sessionWithRecords('curr', DateTime(2026, 10, 22), const [
        // 2 ronde push-up (12 lalu 14) -> hanya 1 PR dengan nilai 14.
        ExerciseRecord(
          exerciseId: 'push_up',
          exerciseName: 'Push-up',
          actualReps: 12,
          isReps: true,
        ),
        ExerciseRecord(
          exerciseId: 'push_up',
          exerciseName: 'Push-up',
          actualReps: 14,
          isReps: true,
        ),
        // Squat sama dengan rekor lama (20) -> bukan PR baru.
        ExerciseRecord(
          exerciseId: 'squat',
          exerciseName: 'Squat',
          actualReps: 20,
          isReps: true,
        ),
        // Plank melampaui rekor lama (30 -> 45).
        ExerciseRecord(
          exerciseId: 'plank',
          exerciseName: 'Plank',
          actualSeconds: 45,
          isReps: false,
        ),
        // Gerakan baru pertama kali dicatat -> first record PR.
        ExerciseRecord(
          exerciseId: 'hollow_hold',
          exerciseName: 'Hollow Hold',
          actualSeconds: 25,
          isReps: false,
        ),
      ]);

      // Sertakan current di dalam previous untuk memastikan otomatis dikecualikan.
      final prs = detectNewPrs(current, [current, ...previous]);
      expect(prs.map((p) => p.exerciseId).toList(), [
        'push_up',
        'plank',
        'hollow_hold',
      ]);

      expect(prs[0].previousBest, 10);
      expect(prs[0].newValue, 14);
      expect(prs[0].improvement, 4);
      expect(prs[0].formattedPreviousBest, '×10');
      expect(prs[0].formattedNewValue, '×14');

      expect(prs[1].previousBest, 30);
      expect(prs[1].newValue, 45);
      expect(prs[1].formattedPreviousBest, '30 dtk');
      expect(prs[1].formattedNewValue, '45 dtk');

      expect(prs[2].isFirstRecord, isTrue);
      expect(prs[2].previousBest, isNull);
      expect(prs[2].formattedNewValue, '25 dtk');
    });
  });

  group('WorkoutRun Fase 3: ganti variasi, HIIT, unilateral, +/- & records', () {
    test('stepEasier & stepHarder mengganti variasi tanpa mereset timer dan menerapkannya ke ronde sisa', () {
      const program = WorkoutProgram(
        id: 't_swap',
        name: 'Tes Variasi',
        level: Level.menengah,
        focus: BodyFocus.push,
        description: '-',
        source: _source,
        rounds: 2,
        restSeconds: 10,
        steps: [
          WorkoutStep(Exercises.pushUp, 30),
          WorkoutStep(Exercises.squat, 30),
        ],
      );

      final run = WorkoutRun(program, weightKg: 70, readySeconds: 0);
      expect(run.canStepEasier, isTrue);
      expect(run.canStepHarder, isTrue);
      expect(run.easierExercise?.id, 'knee_push_up');
      expect(run.harderExercise?.id, 'diamond_push_up');

      // Jalankan 8 detik lalu turunkan variasi ke Knee Push-up.
      for (var i = 0; i < 8; i++) {
        run.tick();
      }
      final swappedDown = run.stepEasier();
      expect(swappedDown?.id, 'knee_push_up');
      expect(run.current.step!.exercise.id, 'knee_push_up');
      // Timer dan progres tidak tereset!
      expect(run.remaining, 22);
      expect(run.spentInPhase, 8);
      expect(run.elapsedSeconds, 8);

      // Ronde 2 untuk gerakan yang sama ikut berubah ke Knee Push-up.
      final round2Push =
          run.phases.where((p) => p.kind == PhaseKind.exercise).toList()[2];
      expect(round2Push.step!.exercise.id, 'knee_push_up');

      // Naikkan variasi dua kali: knee_push_up -> push_up -> diamond_push_up.
      expect(run.stepHarder()?.id, 'push_up');
      expect(run.stepHarder()?.id, 'diamond_push_up');
      expect(run.remaining, 22);
    });

    test('mode Tabata menjalankan 20 dtk kerja / 10 dtk istirahat dengan label ronde 1..8', () {
      final tabata = programById('hiit_tabata')!;
      final run = WorkoutRun(tabata, weightKg: 65, readySeconds: 0);

      final tabataWork =
          run.phases
              .where((p) => p.kind == PhaseKind.exercise && p.isTabata)
              .toList();
      final tabataRest =
          run.phases
              .where((p) => p.kind == PhaseKind.rest && p.isTabata)
              .toList();

      expect(tabataWork, hasLength(8));
      expect(tabataRest, hasLength(7));
      expect(tabataWork.every((p) => p.seconds == 20), isTrue);
      expect(tabataRest.every((p) => p.seconds == 10), isTrue);
      expect(tabataWork.map((p) => p.roundNumber).toList(), [
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
      ]);
      expect(tabataWork.every((p) => p.totalRounds == 8), isTrue);

      while (!run.isFinished) {
        run.tick();
      }
      expect(run.exercisesDone, 8);
      expect(run.records, hasLength(8));
      expect(run.records.every((r) => r.actualSeconds == 20), isTrue);
    });

    test('mode EMOM mengubah sisa detik siklus 60 detik menjadi fase istirahat otomatis', () {
      const emomProgram = WorkoutProgram(
        id: 't_emom',
        name: 'Tes EMOM',
        level: Level.menengah,
        focus: BodyFocus.hiit,
        description: '-',
        source: _source,
        rounds: 1,
        restSeconds: 0,
        format: WorkoutFormat.emom,
        steps: [
          WorkoutStep.reps(Exercises.burpee, 8),
          WorkoutStep.reps(Exercises.squat, 15),
        ],
      );

      final run = WorkoutRun(emomProgram, weightKg: 70, readySeconds: 0);
      expect(run.current.isEmom, isTrue);
      expect(run.current.roundNumber, 1);
      expect(run.current.totalRounds, 2);
      expect(run.remaining, 60);
      expect(run.currentValue, 8);

      // Kerjakan 8 burpee selama 22 detik (tersisa 38 detik dalam menit ke-1).
      for (var i = 0; i < 22; i++) {
        run.tick();
      }
      expect(run.remaining, 38);
      run.completeReps();

      // Masuk fase istirahat otomatis selama 38 detik!
      expect(run.current.kind, PhaseKind.rest);
      expect(run.current.isEmomRest, isTrue);
      expect(run.remaining, 38);
      expect(run.exercisesDone, 1);
      expect(run.records.single.exerciseId, 'burpee');
      expect(run.records.single.actualReps, 8);
      expect(run.records.single.actualSeconds, 22);

      // Habiskan 38 detik sisa -> masuk Menit 2/2.
      for (var i = 0; i < 38; i++) {
        run.tick();
      }
      expect(run.current.kind, PhaseKind.exercise);
      expect(run.current.isEmom, isTrue);
      expect(run.current.roundNumber, 2);
      expect(run.current.step!.exercise.id, 'squat');
      expect(run.remaining, 60);
      expect(run.elapsedSeconds, 60);
    });

    test('gerakan unilateral berwaktu otomatis terbagi Kiri -> 5 dtk transisi -> Kanan', () {
      const program = WorkoutProgram(
        id: 't_uni',
        name: 'Tes Unilateral',
        level: Level.menengah,
        focus: BodyFocus.core,
        description: '-',
        source: _source,
        restSeconds: 0,
        steps: [WorkoutStep(Exercises.sidePlank, 40, perSide: true)],
      );

      final run = WorkoutRun(program, weightKg: 65, readySeconds: 0);
      expect(run.phases, hasLength(3));

      // Fase 0: Sisi kiri 20 dtk.
      expect(run.current.kind, PhaseKind.exercise);
      expect(run.current.side, ExerciseSide.left);
      expect(run.remaining, 20);
      for (var i = 0; i < 20; i++) {
        run.tick();
      }
      expect(run.exercisesDone, 0); // belum dihitung selesai sebelum sisi kanan

      // Fase 1: Transisi ganti sisi 5 dtk (tidak membakar kalori).
      final kcalAfterLeft = run.calories;
      expect(run.current.kind, PhaseKind.sideSwitch);
      expect(run.remaining, 5);
      for (var i = 0; i < 5; i++) {
        run.tick();
      }
      expect(run.calories, kcalAfterLeft);

      // Fase 2: Sisi kanan 20 dtk.
      expect(run.current.kind, PhaseKind.exercise);
      expect(run.current.side, ExerciseSide.right);
      expect(run.remaining, 20);
      for (var i = 0; i < 20; i++) {
        run.tick();
      }

      expect(run.isFinished, isTrue);
      expect(run.exercisesDone, 1); // dihitung tepat 1 gerakan
      expect(run.records, hasLength(1));
      expect(run.records.single.exerciseId, 'side_plank');
      expect(run.records.single.actualSeconds, 40);
      expect(run.records.single.perSide, isTrue);
    });

    test('adjustCurrentValue menggeser +/- repetisi & +/- 5 dtk waktu dan terekam di records', () {
      const program = WorkoutProgram(
        id: 't_adj',
        name: 'Tes Adjust',
        level: Level.pemula,
        focus: BodyFocus.fullBody,
        description: '-',
        source: _source,
        restSeconds: 0,
        steps: [
          WorkoutStep.reps(Exercises.pushUp, 10),
          WorkoutStep(Exercises.plank, 20),
        ],
      );

      final run = WorkoutRun(program, weightKg: 70, readySeconds: 0);
      // Default langsung terisi target 10 reps.
      expect(run.currentValue, 10);
      run.adjustCurrentValue(1);
      run.adjustCurrentValue(1);
      expect(run.currentValue, 12);
      run.adjustCurrentValue(-1);
      expect(run.currentValue, 11);
      run.tick();
      run.completeReps();

      // Masuk plank 20 dtk, tambah +5 dtk jadi 25 dtk.
      expect(run.current.step!.exercise.id, 'plank');
      expect(run.remaining, 20);
      run.adjustCurrentValue(5);
      expect(run.remaining, 25);
      expect(run.currentPhaseSeconds, 25);

      for (var i = 0; i < 25; i++) {
        run.tick();
      }
      expect(run.isFinished, isTrue);
      expect(run.records, hasLength(2));
      expect(run.records[0].actualReps, 11);
      expect(run.records[1].actualSeconds, 25);
    });
  });

  group('voice_coach.dart Fase 3', () {
    test('isyarat pergantian sisi Kiri -> transisi 5 dtk -> Kanan', () {
      const program = WorkoutProgram(
        id: 'v_uni',
        name: 'Tes',
        level: Level.pemula,
        focus: BodyFocus.core,
        description: '-',
        source: _source,
        restSeconds: 0,
        steps: [WorkoutStep(Exercises.sidePlank, 40, perSide: true)],
      );

      final run = WorkoutRun(program, weightKg: 60, readySeconds: 0);
      expect(
        voiceCue(run, phaseChanged: true),
        'Side Plank, 20 detik. Sisi kiri.',
      );

      for (var i = 0; i < 20; i++) {
        run.tick();
      }
      expect(
        voiceCue(run, phaseChanged: true),
        'Ganti sisi kanan dalam lima detik.',
      );

      for (var i = 0; i < 5; i++) {
        run.tick();
      }
      expect(voiceCue(run, phaseChanged: true), 'Sisi kanan.');
    });

    test('isyarat Tabata, EMOM, dan ganti variasi', () {
      final tabata = programById('hiit_tabata')!;
      final tabataRun = WorkoutRun(tabata, weightKg: 60, readySeconds: 0);
      // Lewati pemanasan.
      tabataRun.skip();
      expect(
        voiceCue(tabataRun, phaseChanged: true),
        'Ronde 1 dari 8. Squat Jump, 20 detik.',
      );

      const emomProgram = WorkoutProgram(
        id: 'v_emom',
        name: 'EMOM',
        level: Level.menengah,
        focus: BodyFocus.hiit,
        description: '-',
        source: _source,
        format: WorkoutFormat.emom,
        restSeconds: 0,
        steps: [WorkoutStep.reps(Exercises.burpee, 10)],
      );
      final emomRun = WorkoutRun(emomProgram, weightKg: 60, readySeconds: 0);
      expect(
        voiceCue(emomRun, phaseChanged: true),
        'Menit ke-1. Burpee Penuh, 10 kali.',
      );
      emomRun.tick();
      emomRun.completeReps();
      expect(voiceCue(emomRun, phaseChanged: true), 'Sisa waktu istirahat.');

      expect(swapCue(Exercises.kneePushUp), 'Push-up Lutut.');
    });
  });

  group('Widget test WorkoutPlayerScreen & WorkoutSummaryScreen', () {
    testWidgets('ganti variasi cepat & tombol +/- repetisi langsung tercatat ke sesi dan PR', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final speaker = RecordingSpeaker();
      final state = await _makeState(speaker: speaker);
      // Tambah sesi lama supaya perbandingan PR muncul di layar ringkasan.
      await state.addSession(
        _sessionWithRecords('lama', DateTime(2026, 10, 20, 7), const [
          ExerciseRecord(
            exerciseId: 'knee_push_up',
            exerciseName: 'Push-up Lutut',
            actualReps: 8,
            isReps: true,
          ),
        ]),
      );

      const program = WorkoutProgram(
        id: 'w_push',
        name: 'Tes Dorong',
        level: Level.menengah,
        focus: BodyFocus.push,
        description: '-',
        source: _source,
        restSeconds: 0,
        steps: [WorkoutStep.reps(Exercises.pushUp, 10)],
      );

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const WorkoutPlayerScreen(program: program),
          ),
        ),
      );
      await settle(tester);

      // Lewati fase bersiap.
      await tester.tap(find.text('Mulai'));
      await tester.pump();

      expect(find.text('Push-up'), findsOneWidget);
      expect(find.text('×10'), findsOneWidget);
      expect(find.text('Lebih ringan'), findsOneWidget);
      expect(find.text('Lebih berat'), findsOneWidget);

      // Ganti ke variasi lebih ringan (Push-up Lutut).
      await tester.tap(find.text('Lebih ringan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Push-up Lutut'), findsOneWidget);
      expect(speaker.spoken.last, 'Push-up Lutut.');

      // Geser +2 repetisi menjadi ×12 lalu tekan Selesai.
      await tester.tap(find.byTooltip('Tambah 1 repetisi'));
      await tester.tap(find.byTooltip('Tambah 1 repetisi'));
      await tester.pump();
      expect(find.text('×12'), findsOneWidget);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      // Pindah ke WorkoutSummaryScreen & menampilkan blok Rekor baru (PR).
      expect(find.text('Latihan selesai'), findsOneWidget);
      expect(find.text('Rekor baru'), findsOneWidget);
      expect(find.text('Push-up Lutut'), findsOneWidget);
      expect(find.text('×8 → ×12'), findsOneWidget);
      expect(find.text('×12'), findsOneWidget);

      // Cek sesi terbaru menyimpan ExerciseRecord aktual.
      expect(state.sessions.first.records.single.exerciseId, 'knee_push_up');
      expect(state.sessions.first.records.single.actualReps, 12);
    });

    testWidgets('indikator Tabata, EMOM, dan Sisi kiri/kanan tampil rapi tanpa overflow', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState();

      // 1. Tabata badge.
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.dark),
            home: WorkoutPlayerScreen(
              key: const ValueKey('tabata'),
              program: programById('hiit_tabata')!,
            ),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Mulai')); // lewati bersiap
      await tester.pump();
      await tester.tap(find.text('Lewati')); // lewati pemanasan
      await tester.pump();
      expect(find.text('Tabata · Ronde 1/8'), findsOneWidget);

      // 2. EMOM badge & transisi sisa detik ke fase istirahat.
      const emomProgram = WorkoutProgram(
        id: 'w_emom',
        name: 'Tes EMOM',
        level: Level.menengah,
        focus: BodyFocus.hiit,
        description: '-',
        source: _source,
        format: WorkoutFormat.emom,
        restSeconds: 0,
        steps: [
          WorkoutStep.reps(Exercises.burpee, 8),
          WorkoutStep.reps(Exercises.squat, 12),
        ],
      );
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const WorkoutPlayerScreen(
              key: ValueKey('emom'),
              program: emomProgram,
            ),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Mulai'));
      await tester.pump();
      expect(find.text('EMOM · Menit 1/2'), findsOneWidget);
      expect(find.text('×8'), findsOneWidget);

      await tester.tap(find.text('Selesai'));
      await tester.pump();
      expect(find.text('Sisa waktu istirahat'), findsOneWidget);
      expect(find.text('EMOM · Menit 1/2'), findsOneWidget);

      // 3. Unilateral Sisi kiri -> Ganti sisi kanan -> Sisi kanan.
      const uniProgram = WorkoutProgram(
        id: 'w_uni',
        name: 'Tes Sisi',
        level: Level.pemula,
        focus: BodyFocus.core,
        description: '-',
        source: _source,
        restSeconds: 0,
        steps: [WorkoutStep(Exercises.sidePlank, 30, perSide: true)],
      );
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const WorkoutPlayerScreen(
              key: ValueKey('uni'),
              program: uniProgram,
            ),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Mulai'));
      await tester.pump();
      expect(find.text('Sisi kiri'), findsOneWidget);

      await tester.tap(find.text('Lewati'));
      await tester.pump();
      expect(find.text('Ganti sisi kanan'), findsOneWidget);

      await tester.tap(find.text('Mulai sisi kanan'));
      await tester.pump();
      expect(find.text('Sisi kanan'), findsOneWidget);
    });

    testWidgets('WorkoutSummaryScreen menampilkan perbandingan PR baru di mode gelap', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState();
      await state.addSession(
        _sessionWithRecords('prev', DateTime(2026, 10, 18), const [
          ExerciseRecord(
            exerciseId: 'plank',
            exerciseName: 'Plank',
            actualSeconds: 30,
            isReps: false,
          ),
        ]),
      );
      final latest = _sessionWithRecords('now', DateTime(2026, 10, 22), const [
        ExerciseRecord(
          exerciseId: 'plank',
          exerciseName: 'Plank',
          actualSeconds: 45,
          isReps: false,
        ),
        ExerciseRecord(
          exerciseId: 'squat',
          exerciseName: 'Squat',
          actualReps: 15,
          isReps: true,
        ),
      ]);
      await state.addSession(latest);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.dark),
            home: WorkoutSummaryScreen(session: latest, totalExercises: 2),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rekor baru'), findsOneWidget);
      expect(find.text('Plank'), findsOneWidget);
      expect(find.text('30 dtk → 45 dtk'), findsOneWidget);
      expect(find.text('45 dtk'), findsOneWidget);
      expect(find.text('Squat'), findsOneWidget);
      expect(find.text('Catatan pertama'), findsOneWidget);
      expect(find.text('×15'), findsOneWidget);
    });
  });
}
