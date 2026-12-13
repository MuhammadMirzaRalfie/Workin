import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/data/exercise_poses.dart';
import 'package:home_workout/data/workout_library.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/workout_session.dart';
import 'package:home_workout/services/workout_run.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('BodyFocus 8 kategori & palet anti-slop', () {
    test('memiliki 8 kategori fungsional lengkap dengan label Bahasa Indonesia', () {
      expect(BodyFocus.values, [
        BodyFocus.fullBody,
        BodyFocus.upper,
        BodyFocus.lower,
        BodyFocus.push,
        BodyFocus.pull,
        BodyFocus.core,
        BodyFocus.hiit,
        BodyFocus.mobility,
      ]);
      expect(BodyFocus.push.label, 'Dorong');
      expect(BodyFocus.pull.label, 'Tarik');
      expect(BodyFocus.core.label, 'Inti');
      expect(BodyFocus.hiit.label, 'HIIT & Kardio');
      expect(BodyFocus.mobility.label, 'Mobilitas');
    });

    test('BodyFocus.fromLegacyName memetakan nilai lama & baru secara aman', () {
      expect(BodyFocus.fromLegacyName('chest'), BodyFocus.push);
      expect(BodyFocus.fromLegacyName('abs'), BodyFocus.core);
      expect(BodyFocus.fromLegacyName('legs'), BodyFocus.lower);
      for (final focus in BodyFocus.values) {
        expect(BodyFocus.fromLegacyName(focus.name), focus);
      }
      expect(BodyFocus.fromLegacyName(null), BodyFocus.fullBody);
      expect(BodyFocus.fromLegacyName(''), BodyFocus.fullBody);
      expect(BodyFocus.fromLegacyName('tidak_dikenal'), BodyFocus.fullBody);
    });

    test('palet 8 kategori terang & gelap unik dan bebas warna ungu/violet', () {
      for (final palette in [AppPalette.light, AppPalette.dark]) {
        final colors = [
          for (final focus in BodyFocus.values) palette.focusColor(focus),
        ];
        expect(colors.toSet().length, BodyFocus.values.length);
        for (final color in colors) {
          final hue = HSLColor.fromColor(color).hue;
          expect(
            hue < 270 || hue > 330,
            isTrue,
            reason: 'Warna $color memiliki hue ungu/violet ($hue°)',
          );
        }
      }
    });
  });

  group('Pustaka program 8 kategori, format HIIT, unilateral & figur', () {
    test('semua 8 kategori punya program di level Pemula, Menengah, Lanjutan', () {
      for (final focus in BodyFocus.values) {
        final programs = workoutPrograms.where((p) => p.focus == focus).toList();
        expect(programs, isNotEmpty, reason: focus.label);
        final levels = programs.map((p) => p.level).toSet();
        expect(levels, Level.values.toSet(), reason: focus.label);
      }
    });

    test('protokol Tabata, EMOM, dan Mobilitas terdefinisi dengan benar', () {
      final tabata = programById('hiit_tabata')!;
      expect(tabata.focus, BodyFocus.hiit);
      expect(tabata.format, WorkoutFormat.tabata);
      expect(tabata.exerciseCount, 8);
      expect(tabata.restSeconds, 10);
      expect(tabata.steps.every((s) => s.seconds == 20), isTrue);

      final emom = programById('hiit_emom_lanjutan')!;
      expect(emom.focus, BodyFocus.hiit);
      expect(emom.format, WorkoutFormat.emom);
      expect(emom.restSeconds, 0);
      expect(emom.exerciseCount, 12);
      expect(emom.steps.every((s) => s.seconds == 60), isTrue);

      final mobility = programById('mobility_pemula')!;
      expect(mobility.focus, BodyFocus.mobility);
      expect(mobility.totalMinutes, inInclusiveRange(10, 15));

      // Semua program dapat dijalankan sampai tuntas oleh WorkoutRun.
      for (final program in [tabata, emom, mobility]) {
        final run = WorkoutRun(program, weightKg: 65, readySeconds: 0);
        var safety = 0;
        while (!run.isFinished && safety < 5000) {
          if (run.current.isReps) {
            run.completeReps();
          } else {
            run.tick();
          }
          safety++;
        }
        expect(run.isFinished, isTrue, reason: program.id);
      }
    });

    test('WorkoutStep berdurasi mendukung perSide / unilateralTimed', () {
      const bilateral = WorkoutStep(Exercises.plank, 40);
      expect(bilateral.perSide, isFalse);
      expect(bilateral.unilateralTimed, isFalse);
      expect(bilateral.target, '40 dtk');

      const unilateral = WorkoutStep(Exercises.sidePlank, 40, perSide: true);
      expect(unilateral.perSide, isTrue);
      expect(unilateral.unilateralTimed, isTrue);
      expect(unilateral.seconds, 40);
      expect(unilateral.target, '20 dtk/sisi');

      const unilateralMin = WorkoutStep(
        Exercises.hipFlexorStretch,
        120,
        perSide: true,
      );
      expect(unilateralMin.target, '1 mnt/sisi');
    });

    test('semua gerakan di allExercises & workoutPrograms punya pose valid', () {
      expect(allExercises, isNotEmpty);
      final ids = allExercises.map((e) => e.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'ID gerakan harus unik');

      for (final exercise in allExercises) {
        expect(exerciseById(exercise.id), same(exercise));
        final anim = exerciseAnimations[exercise.id];
        expect(anim, isNotNull, reason: 'Pose hilang untuk ${exercise.id}');
        expect(anim!.frames, isNotEmpty, reason: exercise.id);
      }

      for (final program in workoutPrograms) {
        for (final step in [
          ...program.warmUp,
          ...program.steps,
          ...program.coolDown,
        ]) {
          expect(
            exerciseAnimations.containsKey(step.exercise.id),
            isTrue,
            reason: '${program.id} -> ${step.exercise.id}',
          );
          expect(
            exerciseById(step.exercise.id),
            isNotNull,
            reason: step.exercise.id,
          );
        }
      }
    });

    test('figur yang sebelumnya berbagi pose kini terpisah & berbeda', () {
      expect(
        identical(exerciseAnimations['push_up'], exerciseAnimations['wide_push_up']),
        isFalse,
      );
      expect(
        identical(
          exerciseAnimations['push_up'],
          exerciseAnimations['diamond_push_up'],
        ),
        isFalse,
      );
      expect(
        identical(
          exerciseAnimations['knee_push_up'],
          exerciseAnimations['knee_wide_push_up'],
        ),
        isFalse,
      );
      expect(
        identical(
          exerciseAnimations['pike_push_up'],
          exerciseAnimations['elevated_pike_push_up'],
        ),
        isFalse,
      );
      expect(
        identical(
          exerciseAnimations['prone_yt_raise'],
          exerciseAnimations['prone_ytw_raise'],
        ),
        isFalse,
      );
      expect(exerciseAnimations['elevated_pike_push_up']!.props, isNotEmpty);
      expect(exerciseAnimations['prone_ytw_raise']!.frames.length, greaterThanOrEqualTo(3));
    });
  });

  group('Validitas tangga progresi (leverage ladder)', () {
    test('semua easierId & harderId valid, tidak self-loop, timbal balik, dan asiklik', () {
      final byId = {for (final e in allExercises) e.id: e};

      for (final e in allExercises) {
        if (e.easierId != null) {
          expect(e.easierId, isNot(e.id), reason: '${e.id} menunjuk diri sendiri');
          final easier = byId[e.easierId];
          expect(
            easier,
            isNotNull,
            reason: '${e.id}.easierId (${e.easierId}) tidak ditemukan',
          );
          expect(
            easier!.harderId,
            e.id,
            reason:
                'Ketidakonsistenan timbal balik: ${e.id}.easierId=${easier.id} '
                'tetapi ${easier.id}.harderId=${easier.harderId}',
          );
        }

        if (e.harderId != null) {
          expect(e.harderId, isNot(e.id), reason: '${e.id} menunjuk diri sendiri');
          final harder = byId[e.harderId];
          expect(
            harder,
            isNotNull,
            reason: '${e.id}.harderId (${e.harderId}) tidak ditemukan',
          );
          expect(
            harder!.easierId,
            e.id,
            reason:
                'Ketidakonsistenan timbal balik: ${e.id}.harderId=${harder.id} '
                'tetapi ${harder.id}.easierId=${harder.easierId}',
          );
        }

        // Cek tidak ada siklus ke arah harder.
        final visitedUp = <String>{e.id};
        var currUp = e.harderId;
        while (currUp != null) {
          expect(
            visitedUp.add(currUp),
            isTrue,
            reason: 'Siklus terdeteksi di tangga naik mulai dari ${e.id}',
          );
          currUp = byId[currUp]!.harderId;
        }

        // Cek tidak ada siklus ke arah easier.
        final visitedDown = <String>{e.id};
        var currDown = e.easierId;
        while (currDown != null) {
          expect(
            visitedDown.add(currDown),
            isTrue,
            reason: 'Siklus terdeteksi di tangga turun mulai dari ${e.id}',
          );
          currDown = byId[currDown]!.easierId;
        }
      }
    });

    test('keluarga gerakan utama memiliki tangga progresi terhubung', () {
      List<String> chainFrom(String startId) {
        final result = <String>[];
        String? curr = startId;
        while (curr != null) {
          result.add(curr);
          curr = exerciseById(curr)!.harderId;
        }
        return result;
      }

      expect(chainFrom('wall_push_up'), [
        'wall_push_up',
        'incline_push_up',
        'knee_push_up',
        'push_up',
        'diamond_push_up',
        'decline_push_up',
        'plyo_push_up',
      ]);
      expect(chainFrom('floor_pull'), [
        'floor_pull',
        'towel_row',
        'doorframe_row',
        'table_inverted_row',
      ]);
      expect(chainFrom('box_squat'), ['box_squat', 'squat', 'squat_jump']);
      expect(chainFrom('dead_bug'), [
        'dead_bug',
        'bird_dog',
        'plank',
        'hollow_hold',
        'side_plank',
        'plank_shoulder_tap',
      ]);
    });
  });

  group('Migrasi data v1/v2 → v3 di AppState', () {
    test('memigrasi sesi fokus/ID lama sambil mempertahankan semua data pengguna', () async {
      final legacySessions = [
        {
          'id': 's1',
          'programId': 'chest_pemula',
          'programName': 'Dada Pemula',
          'startedAt': '2026-10-10T07:00:00.000',
          'durationSeconds': 600,
          'calories': 48.5,
          'exercisesDone': 8,
          'effort': 'pas',
        },
        {
          'id': 's2',
          'programId': 'abs_menengah@m2',
          'programName': 'Perut Menengah',
          'startedAt': '2026-10-12T07:00:00.000',
          'durationSeconds': 720,
          'calories': 52.0,
          'exercisesDone': 15,
          'focus': 'abs',
        },
        {
          'id': 's3',
          'programId': 'legs_lanjutan',
          'programName': 'Kaki Lanjutan',
          'startedAt': '2026-10-14T07:00:00.000',
          'durationSeconds': 900,
          'calories': 110.0,
          'exercisesDone': 15,
          'focus': 'legs',
        },
        {
          'id': 's4',
          'programId': 'custom:c1',
          'programName': 'Rutinitas Pagi',
          'startedAt': '2026-10-15T07:00:00.000',
          'durationSeconds': 420,
          'calories': 35.0,
          'exercisesDone': 6,
          'focus': 'chest',
        },
      ];

      final legacyCustomWorkouts = [
        {
          'id': 'c1',
          'name': 'Rutinitas Pagi',
          'rounds': 2,
          'restSeconds': 20,
          'withWarmUp': true,
          'items': [
            {
              'exerciseId': 'incline_push_up',
              'amount': 10,
              'isReps': true,
              'perSide': false,
            },
            {
              'exerciseId': 'bicycle_crunch',
              'amount': 12,
              'isReps': true,
              'perSide': true,
            },
            {
              'exerciseId': 'box_squat',
              'amount': 12,
              'isReps': true,
              'perSide': false,
            },
            {
              'exerciseId': 'prone_yt_raise',
              'amount': 10,
              'isReps': true,
              'perSide': false,
            },
          ],
        },
      ];

      final legacyWeightLog = [
        {'date': '2026-10-01T00:00:00.000', 'kg': 71.5},
        {'date': '2026-10-14T00:00:00.000', 'kg': 70.2},
      ];

      final legacyPlan = {
        'startedOn': '2026-10-05T00:00:00.000',
        'level': 'pemula',
        'sessionsPerWeek': 3,
      };

      SharedPreferences.setMockInitialValues({
        'weightKg': 70.2,
        'weeklyTargetDays': 3,
        'level': 'pemula',
        'sessions': jsonEncode(legacySessions),
        'customWorkouts': jsonEncode(legacyCustomWorkouts),
        'weightLog': jsonEncode(legacyWeightLog),
        'plan': jsonEncode(legacyPlan),
      });

      final prefs = await SharedPreferences.getInstance();
      final state = AppState(
        prefs,
        clock: () => DateTime(2026, 10, 16, 8),
      );

      expect(state.schemaVersion, AppState.currentSchemaVersion);
      expect(prefs.getInt('schemaVersion'), 3);

      // Semua 4 sesi tetap utuh dan termigrasi aman.
      expect(state.sessions, hasLength(4));
      final byId = {for (final s in state.sessions) s.id: s};

      expect(byId['s1']!.programId, 'push_pemula');
      expect(byId['s1']!.focus, BodyFocus.push);
      expect(byId['s1']!.effort, Effort.pas);
      expect(byId['s1']!.calories, 48.5);

      expect(byId['s2']!.programId, 'core_menengah@m2');
      expect(byId['s2']!.focus, BodyFocus.core);

      expect(byId['s3']!.programId, 'legs_lanjutan');
      expect(byId['s3']!.focus, BodyFocus.lower);

      expect(byId['s4']!.programId, 'custom:c1');
      expect(byId['s4']!.focus, BodyFocus.push);

      // Berat badan, rencana 4 minggu, dan custom workout tidak hilang.
      expect(state.weightKg, 70.2);
      expect(state.weightLog, hasLength(2));
      expect(state.plan, isNotNull);
      expect(state.plan!.sessionsPerWeek, 3);
      expect(state.planStatus, isNotNull);

      expect(state.customWorkouts, hasLength(1));
      final customProgram = programFromCustom(state.customWorkouts.single);
      expect(customProgram.steps, hasLength(4));

      // Lookup ID program lama di pustaka tetap berfungsi.
      expect(programById('chest_pemula')?.id, 'push_pemula');
      expect(programById('abs_lanjutan@m3')?.id, 'core_lanjutan');
      expect(programById('legs_pemula')?.focus, BodyFocus.lower);

      // Memuat ulang AppState dari penyimpanan yang sudah termigrasi tetap idempoten.
      final reloaded = AppState(prefs, clock: () => DateTime(2026, 10, 16, 8));
      expect(reloaded.sessions, hasLength(4));
      expect(
        reloaded.sessions.firstWhere((s) => s.id == 's1').focus,
        BodyFocus.push,
      );
      expect(
        reloaded.sessions.firstWhere((s) => s.id == 's2').programId,
        'core_menengah@m2',
      );
    });
  });
}
