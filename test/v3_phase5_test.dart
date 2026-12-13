import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/models/custom_workout.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/training_plan.dart';
import 'package:home_workout/models/workout_session.dart';
import 'package:home_workout/screens/progress_screen.dart';
import 'package:home_workout/services/backup.dart';
import 'package:home_workout/services/pr_tracker.dart';
import 'package:home_workout/services/reminders.dart';
import 'package:home_workout/services/stats.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:home_workout/widgets/settings_sections.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show usePhoneScreen;

class _SpyReminders implements ReminderScheduler {
  ReminderSettings? lastSettings;
  List<ScheduledReminder> lastPlan = const [];
  int applyCount = 0;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> apply(
    ReminderSettings settings, {
    List<ScheduledReminder> plan = const [],
  }) async {
    applyCount++;
    lastSettings = settings;
    lastPlan = plan;
  }

  @override
  Future<void> cancelForDate(DateTime date) async {}
}

class _FakeBackupSharer implements BackupSharer {
  _FakeBackupSharer({this.result = false});

  final bool result;
  String? sharedContent;
  String? sharedSubject;

  @override
  Future<bool> shareJson({
    required String jsonContent,
    required String subject,
  }) async {
    sharedContent = jsonContent;
    sharedSubject = subject;
    return result;
  }
}

WorkoutSession _session({
  required String id,
  required DateTime at,
  String programId = 'push_pemula',
  String programName = 'Dorong Pemula',
  BodyFocus? focus = BodyFocus.push,
  int durationSeconds = 900,
  double calories = 80,
  int exercisesDone = 8,
  Effort? effort,
  List<ExerciseRecord> records = const [],
}) => WorkoutSession(
  id: id,
  programId: programId,
  programName: programName,
  startedAt: at,
  durationSeconds: durationSeconds,
  calories: calories,
  exercisesDone: exercisesDone,
  focus: focus,
  effort: effort,
  records: records,
);

Future<AppState> _makeState(
  Map<String, Object> prefs, {
  required DateTime now,
  ReminderScheduler reminders = const NoopReminderScheduler(),
}) async {
  SharedPreferences.setMockInitialValues({'weightKg': 68.0, ...prefs});
  return AppState(
    await SharedPreferences.getInstance(),
    clock: () => now,
    reminders: reminders,
  );
}

void main() {
  group('stats.dart — computeStreak', () {
    test('riwayat kosong mengembalikan streak 0', () {
      final result = computeStreak(const [], DateTime(2026, 12, 13, 18));
      expect(result.currentStreak, 0);
      expect(result.bestStreak, 0);
      expect(result.activeToday, isFalse);
      expect(result.scheduleBased, isFalse);
    });

    test('tanpa jadwal menghitung hari berturut-turut dan menggabungkan sesi di hari sama', () {
      final now = DateTime(2026, 12, 13, 20);
      final sessions = [
        _session(id: '1', at: DateTime(2026, 12, 11, 7)),
        _session(id: '2', at: DateTime(2026, 12, 12, 8)),
        _session(id: '3', at: DateTime(2026, 12, 13, 7)),
        _session(id: '4', at: DateTime(2026, 12, 13, 18)), // hari sama
      ];
      final result = computeStreak(sessions, now);
      expect(result.currentStreak, 3);
      expect(result.bestStreak, 3);
      expect(result.activeToday, isTrue);
      expect(result.scheduleBased, isFalse);
    });

    test('tanpa jadwal: belum latihan hari ini tapi kemarin latihan masih menjaga streak', () {
      final now = DateTime(2026, 12, 13, 10);
      final sessions = [
        _session(id: 'a', at: DateTime(2026, 12, 1, 7)),
        _session(id: 'b', at: DateTime(2026, 12, 2, 7)),
        _session(id: 'c', at: DateTime(2026, 12, 3, 7)),
        _session(id: 'd', at: DateTime(2026, 12, 4, 7)),
        // Jeda lalu mulai lagi 11 & 12 Des.
        _session(id: 'e', at: DateTime(2026, 12, 11, 7)),
        _session(id: 'f', at: DateTime(2026, 12, 12, 7)),
      ];
      final result = computeStreak(sessions, now);
      expect(result.currentStreak, 2);
      expect(result.bestStreak, 4);
      expect(result.activeToday, isFalse);
    });

    test('tanpa jadwal: melewatkan kemarin memutus currentStreak namun bestStreak tetap', () {
      final now = DateTime(2026, 12, 13, 10);
      final sessions = [
        _session(id: '1', at: DateTime(2026, 12, 9, 7)),
        _session(id: '2', at: DateTime(2026, 12, 10, 7)),
        _session(id: '3', at: DateTime(2026, 12, 11, 7)),
      ];
      final result = computeStreak(sessions, now);
      expect(result.currentStreak, 0);
      expect(result.bestStreak, 3);
      expect(result.activeToday, isFalse);
    });

    test('dengan jadwal aktif: hari istirahat & tanggal dilewati tidak memutus streak', () {
      // 7 Des 2026 = Senin. Jadwal: Sen (1), Rab (3), Jum (5).
      final plan = TrainingPlan(
        startedOn: DateTime(2026, 12, 7),
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [DateTime.monday, DateTime.wednesday, DateTime.friday],
        skippedDates: const ['2026-12-09'], // Rabu sengaja dilewati
      );

      final sessions = [
        _session(id: 'mon', at: DateTime(2026, 12, 7, 17)),
        _session(id: 'fri', at: DateTime(2026, 12, 11, 17)),
      ];

      // Cek di hari Sabtu 12 Des (hari istirahat): streak tetap 2.
      final saturday = computeStreak(sessions, DateTime(2026, 12, 12, 12), plan: plan);
      expect(saturday.scheduleBased, isTrue);
      expect(saturday.currentStreak, 2);
      expect(saturday.bestStreak, 2);

      // Tambah sesi mobilitas di hari istirahat Sabtu -> streak jadi 3.
      final withRestMobility = [
        ...sessions,
        _session(
          id: 'sat_mob',
          at: DateTime(2026, 12, 12, 18),
          programId: 'mobility_pemula',
          focus: BodyFocus.mobility,
        ),
      ];
      final sunday = computeStreak(
        withRestMobility,
        DateTime(2026, 12, 13, 12),
        plan: plan,
      );
      expect(sunday.currentStreak, 3);
      expect(sunday.bestStreak, 3);

      // Jika Senin 14 Des terlewat tanpa skippedDates, di Selasa 15 Des streak putus.
      final tuesday = computeStreak(
        withRestMobility,
        DateTime(2026, 12, 15, 12),
        plan: plan,
      );
      expect(tuesday.currentStreak, 0);
      expect(tuesday.bestStreak, 3);
    });
  });

  group('stats.dart — computeCategoryBalance & monthlyTotals', () {
    test('computeCategoryBalance membedakan jendela 7 hari & 30 hari untuk 8 kategori', () {
      final now = DateTime(2026, 12, 13, 20);
      final sessions = [
        // Dalam 7 hari terakhir (7–13 Des):
        _session(
          id: 's1',
          at: DateTime(2026, 12, 13, 8),
          focus: BodyFocus.push,
          durationSeconds: 1200, // 20 mnt
        ),
        _session(
          id: 's2',
          at: DateTime(2026, 12, 10, 8),
          focus: BodyFocus.pull,
          durationSeconds: 600, // 10 mnt
        ),
        // Dalam 30 hari tapi di luar 7 hari:
        _session(
          id: 's3',
          at: DateTime(2026, 12, 1, 8),
          programId: 'lower_pemula',
          focus: null, // diinfer dari programId -> lower
          durationSeconds: 900,
        ),
        // Di luar 30 hari:
        _session(
          id: 's4',
          at: DateTime(2026, 11, 1, 8),
          focus: BodyFocus.hiit,
          durationSeconds: 900,
        ),
      ];

      final week = computeCategoryBalance(sessions, now, days: 7);
      expect(week, hasLength(BodyFocus.values.length));
      final push7 = week.firstWhere((e) => e.focus == BodyFocus.push);
      final pull7 = week.firstWhere((e) => e.focus == BodyFocus.pull);
      final lower7 = week.firstWhere((e) => e.focus == BodyFocus.lower);
      expect(push7.sessions, 1);
      expect(push7.minutes, 20);
      expect(push7.share, closeTo(0.5, 0.001));
      expect(pull7.sessions, 1);
      expect(lower7.sessions, 0);

      final month = computeCategoryBalance(sessions, now, days: 30);
      final lower30 = month.firstWhere((e) => e.focus == BodyFocus.lower);
      final hiit30 = month.firstWhere((e) => e.focus == BodyFocus.hiit);
      expect(lower30.sessions, 1);
      expect(hiit30.sessions, 0);
      final totalShare = month.fold<double>(0, (sum, e) => sum + e.share);
      expect(totalShare, closeTo(1.0, 0.001));
    });

    test('monthlyTotals mengagregasi 6 bulan terakhir melintasi batas tahun', () {
      final now = DateTime(2026, 2, 15, 10);
      final sessions = [
        _session(
          id: 'sep',
          at: DateTime(2025, 9, 10, 7),
          durationSeconds: 600,
          calories: 60,
        ),
        _session(
          id: 'dec',
          at: DateTime(2025, 12, 20, 7),
          durationSeconds: 1200,
          calories: 120,
        ),
        _session(
          id: 'feb1',
          at: DateTime(2026, 2, 1, 7),
          durationSeconds: 900,
          calories: 90,
        ),
        _session(
          id: 'feb2',
          at: DateTime(2026, 2, 14, 7),
          durationSeconds: 300,
          calories: 35,
        ),
        // Di luar jendela 6 bulan (Agt 2025):
        _session(
          id: 'old',
          at: DateTime(2025, 8, 30, 7),
          durationSeconds: 1000,
          calories: 100,
        ),
      ];

      final totals = monthlyTotals(sessions, now, months: 6);
      expect(totals, hasLength(6));
      expect(totals.first.year, 2025);
      expect(totals.first.month, 9);
      expect(totals.first.total.sessions, 1);
      expect(totals.first.total.minutes, 10);

      expect(totals[3].year, 2025);
      expect(totals[3].month, 12);
      expect(totals[3].total.calories, 120);

      expect(totals.last.year, 2026);
      expect(totals.last.month, 2);
      expect(totals.last.total.sessions, 2);
      expect(totals.last.total.minutes, 20);
      expect(totals.last.total.calories, 125);
    });
  });

  group('pr_tracker.dart — progressionPositionFor', () {
    test('melacak tangga progresi push_up dengan posisi, easier & harder tepat', () {
      final pos = progressionPositionFor('push_up');
      expect(pos, isNotNull);
      expect(pos!.hasLadder, isTrue);
      expect(pos.easier?.id, 'knee_push_up');
      expect(pos.harder?.id, 'diamond_push_up');
      expect(pos.steps.first.id, 'wall_push_up');
      expect(pos.stepNumber, greaterThan(1));
      expect(pos.totalSteps, greaterThanOrEqualTo(5));
      expect(pos.isTop, isFalse);

      final topPos = progressionPositionFor(pos.steps.last.id);
      expect(topPos?.isTop, isTrue);
      expect(topPos?.harder, isNull);

      expect(progressionPositionFor('tidak_ada'), isNull);
    });
  });

  group('backup.dart & AppState — Backup → Reset → Restore JSON', () {
    test('siklus Backup → Reset → Restore memulihkan seluruh data & SharedPreferences tanpa hilang', () async {
      final now = DateTime(2026, 12, 13, 19, 30);
      final spy = _SpyReminders();
      final source = await _makeState({}, now: now, reminders: spy);

      await source.saveProfile(
        weightKg: 71.5,
        weeklyTargetDays: 5,
        level: Level.menengah,
      );
      await source.setThemeMode(ThemeMode.dark);
      await source.setVoiceEnabled(false);
      await source.startPlan(
        level: Level.menengah,
        splitStyle: SplitStyle.custom,
        trainingDays: const [DateTime.monday, DateTime.wednesday, DateTime.friday],
        customDayFocus: const {
          DateTime.monday: BodyFocus.push,
          DateTime.wednesday: BodyFocus.pull,
          DateTime.friday: BodyFocus.lower,
        },
        offerRestDayMobility: false,
      );
      await source.skipMissedPlanDay(DateTime(2026, 12, 11));
      await source.addSession(
        _session(
          id: 'ses-1',
          at: DateTime(2026, 12, 12, 7, 30),
          programId: 'push_menengah',
          programName: 'Dorong Menengah',
          focus: BodyFocus.push,
          durationSeconds: 1080,
          calories: 112.5,
          exercisesDone: 12,
          effort: Effort.pas,
          records: const [
            ExerciseRecord(
              exerciseId: 'push_up',
              exerciseName: 'Push-up',
              actualReps: 18,
              isReps: true,
            ),
          ],
        ),
      );
      await source.saveCustomWorkout(
        const CustomWorkout(
          id: 'cw-1',
          name: 'Pagi Ringkas',
          items: [
            CustomItem(exerciseId: 'push_up', amount: 12, isReps: true),
            CustomItem(exerciseId: 'plank', amount: 45, isReps: false),
          ],
          rounds: 3,
          restSeconds: 20,
          withWarmUp: false,
        ),
      );
      await source.setReminder(
        const ReminderSettings(
          enabled: true,
          hour: 6,
          minute: 45,
          weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
          streakReminderEnabled: true,
          streakHour: 20,
          streakMinute: 30,
        ),
      );
      await source.logWeight(70.8);

      // 1. Ekspor JSON
      final exported = source.exportBackupJson();
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect(decoded['app'], 'Workin');
      expect(decoded['schemaVersion'], 3);
      expect(decoded['exportedAt'], now.toIso8601String());

      // 2. Reset total (SharedPreferences kosong + AppState baru)
      SharedPreferences.setMockInitialValues({});
      final resetPrefs = await SharedPreferences.getInstance();
      final restoreSpy = _SpyReminders();
      final restored = AppState(
        resetPrefs,
        clock: () => now,
        reminders: restoreSpy,
      );
      expect(restored.hasProfile, isFalse);
      expect(restored.sessions, isEmpty);
      expect(restored.customWorkouts, isEmpty);
      expect(restored.plan, isNull);

      // 3. Pulihkan dari JSON
      final payload = await restored.restoreFromBackupJson(exported);
      expect(payload.sessionCount, 1);
      expect(payload.customWorkoutCount, 1);
      expect(restored.weightKg, 70.8);
      expect(restored.weeklyTargetDays, 5);
      expect(restored.level, Level.menengah);
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.voiceEnabled, isFalse);
      expect(restored.plan?.splitStyle, SplitStyle.custom);
      expect(restored.plan?.trainingDays, [1, 3, 5]);
      expect(restored.plan?.customDayFocus[3], BodyFocus.pull);
      expect(restored.plan?.offerRestDayMobility, isFalse);
      expect(restored.plan?.skippedDates, ['2026-12-11']);
      expect(restored.sessions.single.id, 'ses-1');
      expect(restored.sessions.single.effort, Effort.pas);
      expect(restored.sessions.single.records.single.actualReps, 18);
      expect(restored.customWorkouts.single.name, 'Pagi Ringkas');
      expect(restored.customWorkouts.single.items, hasLength(2));
      expect(restored.reminder.enabled, isTrue);
      expect(restored.reminder.hour, 6);
      expect(restored.reminder.minute, 45);
      expect(restored.reminder.streakReminderEnabled, isTrue);
      expect(restored.reminder.streakHour, 20);
      expect(restored.reminder.streakMinute, 30);
      expect(restored.weightLog.last.kg, 70.8);
      expect(restoreSpy.applyCount, greaterThanOrEqualTo(1));

      // 4. Pastikan tersimpan permanen di SharedPreferences (muat ulang AppState baru)
      final reloaded = AppState(resetPrefs, clock: () => now);
      expect(reloaded.weightKg, 70.8);
      expect(reloaded.level, Level.menengah);
      expect(reloaded.themeMode, ThemeMode.dark);
      expect(reloaded.sessions.single.records.single.actualReps, 18);
      expect(reloaded.customWorkouts.single.name, 'Pagi Ringkas');
      expect(reloaded.plan?.splitStyle, SplitStyle.custom);
    });

    test('mendukung migrasi cadangan skema v1/v2 ke v3', () {
      final legacyJson = jsonEncode({
        'app': 'home_workout',
        'schemaVersion': 2,
        'exportedAt': '2026-10-23T08:00:00.000',
        'data': {
          'weightKg': 65.0,
          'weeklyTargetDays': 3,
          'level': 'pemula',
          'sessions': [
            {
              'id': 'old-1',
              'programId': 'chest_pemula',
              'programName': 'Dada Pemula',
              'startedAt': '2026-10-22T07:00:00.000',
              'durationSeconds': 600,
              'calories': 52.0,
              'exercisesDone': 8,
              'focus': 'chest',
            },
          ],
          'plan': {
            'startedOn': '2026-10-20T00:00:00.000',
            'level': 'pemula',
            'sessionsPerWeek': 3,
          },
          'reminder': {
            'enabled': true,
            'hour': 17,
            'minute': 0,
            'weekdays': [1, 3, 5],
          },
        },
      });

      final parsed = parseAndValidateBackupJson(legacyJson);
      expect(parsed.schemaVersion, 2);
      expect(parsed.sessions.single.programId, 'push_pemula');
      expect(parsed.sessions.single.focus, BodyFocus.push);
      expect(parsed.plan?.splitStyle, SplitStyle.hybrid);
      expect(parsed.plan?.trainingDays, [1, 3, 5]);
      expect(parsed.reminder?.streakReminderEnabled, isFalse);
      expect(parsed.weightLog.single.kg, 65.0);
    });

    test('menolak JSON korup atau skema tidak valid tanpa mengubah state', () async {
      final state = await _makeState({}, now: DateTime(2026, 12, 13, 10));
      await state.addSession(_session(id: 'keep', at: DateTime(2026, 12, 13, 8)));

      final invalidInputs = <String>[
        '',
        '{bukan json',
        '[]',
        '{"app":"AplikasiLain","schemaVersion":3,"data":{"level":"pemula"}}',
        '{"app":"Workin","schemaVersion":99,"data":{"level":"pemula"}}',
        '{"app":"Workin","schemaVersion":3,"data":{}}',
        '{"app":"Workin","schemaVersion":3,"data":{"weightKg":10}}',
        '{"app":"Workin","schemaVersion":3,"data":{"sessions":[{"id":"x"}]}}',
      ];

      for (final raw in invalidInputs) {
        await expectLater(
          () => state.restoreFromBackupJson(raw),
          throwsA(isA<BackupValidationException>()),
        );
      }

      // State asli tidak berubah sama sekali.
      expect(state.sessions.single.id, 'keep');
      expect(state.weightKg, 68.0);
    });
  });

  group('Widget test — ProgressScreen & BackupSetting', () {
    testWidgets('ProgressScreen menampilkan Streak, toggle Mingguan/Bulanan, Keseimbangan Otot & PR + Tangga Progresi', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final now = DateTime(2026, 12, 13, 18); // Minggu
      final state = await _makeState({}, now: now);
      await state.addSession(
        _session(
          id: 's1',
          at: DateTime(2026, 12, 12, 8),
          programId: 'pull_pemula',
          programName: 'Tarik Pemula',
          focus: BodyFocus.pull,
          durationSeconds: 900,
          calories: 75,
        ),
      );
      await state.addSession(
        _session(
          id: 's2',
          at: DateTime(2026, 12, 13, 8),
          programId: 'push_menengah',
          programName: 'Dorong Menengah',
          focus: BodyFocus.push,
          durationSeconds: 1200,
          calories: 110,
          records: const [
            ExerciseRecord(
              exerciseId: 'push_up',
              exerciseName: 'Push-up',
              actualReps: 18,
              isReps: true,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const ProgressScreen(),
          ),
        ),
      );

      // 1. Streak card (2 hari aktif hari ini)
      expect(find.text('Streak saat ini'), findsOneWidget);
      expect(find.text('Aktif hari ini'), findsOneWidget);
      expect(find.text('2 hari'), findsNWidgets(2)); // saat ini & terbaik

      // 2. Toggle Mingguan -> Bulanan & ganti metrik ke Sesi / Menit
      expect(find.text('Minggu ini'), findsOneWidget);
      await tester.tap(find.text('Bulanan'));
      await tester.pumpAndSettle();
      expect(find.text('6 bulan terakhir'), findsOneWidget);

      await tester.tap(find.text('Menit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sesi'));
      await tester.pumpAndSettle();

      // 3. Keseimbangan Otot (toggle 7 hari / 30 hari)
      await tester.ensureVisible(find.text('Keseimbangan otot'));
      await tester.pumpAndSettle();
      expect(find.text('Keseimbangan otot'), findsOneWidget);
      expect(find.text('Dorong'), findsOneWidget);
      expect(find.text('Tarik'), findsOneWidget);
      await tester.tap(find.text('7 hari'));
      await tester.pumpAndSettle();
      expect(find.textContaining('2 sesi · 35 mnt dalam 7 hari terakhir'), findsOneWidget);

      // 4. Rekor Terbaik (PR) & Tangga Progresi
      await tester.ensureVisible(find.text('Rekor terbaik'));
      await tester.pumpAndSettle();
      expect(find.text('Push-up'), findsOneWidget);
      expect(find.text('×18'), findsOneWidget);
      expect(find.textContaining('Berikutnya: Diamond Push-up'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProgressScreen rapi di mode gelap tanpa overflow', (tester) async {
      usePhoneScreen(tester);
      final state = await _makeState({}, now: DateTime(2026, 12, 13, 18));
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.dark),
            home: const ProgressScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Streak saat ini'), findsOneWidget);
      expect(find.text('Rekor terbaik'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BackupSetting: ekspor menyalin JSON, impor validasi error & konfirmasi pemulihan', (
      tester,
    ) async {
      usePhoneScreen(tester);
      String? clipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              clipboardText = (call.arguments as Map)['text'] as String?;
              return null;
            }
            if (call.method == 'Clipboard.getData') {
              return <String, dynamic>{'text': clipboardText};
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final now = DateTime(2026, 12, 13, 18);
      final state = await _makeState({}, now: now);
      await state.addSession(
        _session(
          id: 'orig-1',
          at: DateTime(2026, 12, 13, 8),
          programName: 'Dorong Pemula',
        ),
      );
      final sharer = _FakeBackupSharer(result: true);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: BackupSetting(sharer: sharer),
              ),
            ),
          ),
        ),
      );

      // 1a. Bagikan teks JSON lewat sharer
      await tester.tap(find.text('Ekspor cadangan JSON'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bagikan teks JSON'));
      await tester.pumpAndSettle();
      expect(sharer.sharedContent, contains('"app": "Workin"'));

      // 1b. Ekspor JSON ke clipboard
      await tester.tap(find.text('Ekspor cadangan JSON'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salin ke papan klip'));
      await tester.pumpAndSettle();

      expect(clipboardText, isNotNull);
      expect(clipboardText, contains('"app": "Workin"'));
      expect(find.text('Cadangan JSON disalin ke papan klip'), findsOneWidget);

      // Hapus sesi di state saat ini untuk menguji pemulihan.
      await state.deleteSession('orig-1');
      expect(state.sessions, isEmpty);

      // 2. Buka dialog impor & coba JSON korup -> tampil pesan error spesifik
      await tester.tap(find.text('Pulihkan cadangan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '{rusak');
      await tester.tap(find.text('Pulihkan cadangan').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Format JSON tidak valid'),
        findsOneWidget,
      );
      expect(state.sessions, isEmpty);

      // 3. Tempel cadangan valid dari papan klip -> dialog konfirmasi -> pulihkan
      await tester.tap(find.text('Tempel dari papan klip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pulihkan cadangan').last);
      await tester.pumpAndSettle();
      expect(find.text('Timpa data saat ini?'), findsOneWidget);

      await tester.tap(find.text('Ya, pulihkan'));
      await tester.pumpAndSettle();

      expect(state.sessions, hasLength(1));
      expect(state.sessions.single.id, 'orig-1');
      expect(
        find.textContaining('Data berhasil dipulihkan'),
        findsOneWidget,
      );
    });
  });
}
