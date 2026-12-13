import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/training_plan.dart';
import 'package:home_workout/models/workout_session.dart';
import 'package:home_workout/screens/home_screen.dart';
import 'package:home_workout/screens/plan_screen.dart';
import 'package:home_workout/screens/programs_screen.dart';
import 'package:home_workout/services/plan_builder.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:home_workout/widgets/workin_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show usePhoneScreen;

WorkoutSession _session(
  DateTime at,
  String programId, {
  BodyFocus? focus,
}) => WorkoutSession(
  id: '${at.toIso8601String()}-$programId',
  programId: programId,
  programName: programId,
  startedAt: at,
  durationSeconds: 720,
  calories: 65,
  exercisesDone: 6,
  focus: focus,
);

Future<AppState> _makeState(
  Map<String, Object> prefs, {
  required DateTime now,
}) async {
  SharedPreferences.setMockInitialValues({'weightKg': 68.0, ...prefs});
  return AppState(
    await SharedPreferences.getInstance(),
    clock: () => now,
  );
}

Widget _wrapApp(
  AppState state,
  Widget home, {
  Brightness brightness = Brightness.light,
}) {
  return AppScope(
    state: state,
    child: MaterialApp(
      theme: buildAppTheme(brightness),
      home: home,
    ),
  );
}

void main() {
  group('TrainingPlan JSON & migrasi backward-compatible', () {
    test('JSON TrainingPlan v2 tanpa field baru dimigrasi otomatis', () {
      final legacyJson = <String, dynamic>{
        'startedOn': '2026-10-05T00:00:00.000',
        'level': 'menengah',
        'sessionsPerWeek': 4,
      };
      final plan = TrainingPlan.fromJson(legacyJson);

      expect(plan.startedOn, DateTime(2026, 10, 5));
      expect(plan.level, Level.menengah);
      expect(plan.sessionsPerWeek, 4);
      expect(plan.splitStyle, SplitStyle.hybrid);
      expect(plan.trainingDays, [1, 2, 4, 5]);
      expect(plan.customDayFocus, isEmpty);
      expect(plan.offerRestDayMobility, isTrue);
      expect(plan.skippedDates, isEmpty);
    });

    test('JSON TrainingPlan v3 bolak-balik lengkap & normalisasi data', () {
      final plan = TrainingPlan(
        startedOn: DateTime(2026, 10, 5, 14, 30),
        level: Level.pemula,
        splitStyle: SplitStyle.custom,
        trainingDays: const [5, 1, 3, 1],
        customDayFocus: const {
          1: BodyFocus.push,
          3: BodyFocus.pull,
          5: BodyFocus.hiit,
        },
        offerRestDayMobility: false,
        skippedDates: const ['2026-10-07', '2026-10-05', '2026-10-07'],
      );
      final roundTrip = TrainingPlan.fromJson(
        jsonDecode(jsonEncode(plan.toJson())) as Map<String, dynamic>,
      );

      expect(roundTrip.startedOn, DateTime(2026, 10, 5));
      expect(roundTrip.splitStyle, SplitStyle.custom);
      expect(roundTrip.trainingDays, [1, 3, 5]);
      expect(roundTrip.sessionsPerWeek, 3);
      expect(roundTrip.customDayFocus, {
        1: BodyFocus.push,
        3: BodyFocus.pull,
        5: BodyFocus.hiit,
      });
      expect(roundTrip.offerRestDayMobility, isFalse);
      expect(roundTrip.skippedDates, ['2026-10-05', '2026-10-07']);
    });

    test('customDayFocus menerima nama fokus lama v1/v2 secara aman', () {
      final plan = TrainingPlan.fromJson({
        'startedOn': '2026-10-05T00:00:00.000',
        'level': 'pemula',
        'splitStyle': 'custom',
        'trainingDays': [1, 3, 5],
        'customDayFocus': {'1': 'chest', '3': 'legs', '5': 'abs'},
      });

      expect(plan.customDayFocus[1], BodyFocus.push);
      expect(plan.customDayFocus[3], BodyFocus.lower);
      expect(plan.customDayFocus[5], BodyFocus.core);
    });
  });

  group('plan_builder: 5 pola SplitStyle, pemetaan Sen-Min & mobilitas', () {
    // 5 Okt 2026 = Senin.
    final monday = DateTime(2026, 10, 5);

    test('semua 5 pola SplitStyle memetakan fokus dan program sesuai aturan', () {
      expect(
        splitForStyle(SplitStyle.fullBody, const [1, 3, 5]),
        const [BodyFocus.fullBody, BodyFocus.fullBody, BodyFocus.fullBody],
      );
      expect(
        splitForStyle(SplitStyle.upperLower, const [1, 2, 4, 5]),
        const [
          BodyFocus.upper,
          BodyFocus.lower,
          BodyFocus.upper,
          BodyFocus.lower,
        ],
      );
      expect(
        splitForStyle(SplitStyle.pushPullLegs, const [1, 3, 5]),
        const [BodyFocus.push, BodyFocus.pull, BodyFocus.lower],
      );
      expect(
        splitForStyle(SplitStyle.pushPullLegs, const [1, 2, 3, 4, 5, 6]),
        const [
          BodyFocus.push,
          BodyFocus.pull,
          BodyFocus.lower,
          BodyFocus.push,
          BodyFocus.pull,
          BodyFocus.lower,
        ],
      );
      expect(
        splitForStyle(SplitStyle.hybrid, const [1, 2, 4, 5]),
        const [
          BodyFocus.upper,
          BodyFocus.lower,
          BodyFocus.hiit,
          BodyFocus.core,
        ],
      );
      expect(
        splitForStyle(
          SplitStyle.custom,
          const [2, 4, 6],
          customDayFocus: const {
            2: BodyFocus.pull,
            4: BodyFocus.hiit,
            6: BodyFocus.mobility,
          },
        ),
        const [BodyFocus.pull, BodyFocus.hiit, BodyFocus.mobility],
      );
    });

    test('pemetaan hari Sen-Min menghasilkan status workout & restMobility', () {
      final plan = TrainingPlan(
        startedOn: monday,
        level: Level.menengah,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
        offerRestDayMobility: true,
      );

      final mon = dayPlanForDate(plan, const [], monday);
      expect(mon.status, DayPlanStatus.workout);
      expect(mon.focus, BodyFocus.push);
      expect(mon.program?.id, 'push_menengah');
      expect(mon.weekNumber, 1);

      // Selasa (hari istirahat) saat Senin sudah selesai → tawarkan mobilitas.
      final monDone = [_session(DateTime(2026, 10, 5, 8), 'push_menengah')];
      final tue = dayPlanForDate(plan, monDone, DateTime(2026, 10, 6));
      expect(tue.status, DayPlanStatus.restMobility);
      expect(tue.isTrainingDay, isFalse);
      expect(tue.mobilityProgram?.focus, BodyFocus.mobility);
      expect(tue.mobilityProgram?.id, 'mobility_menengah');
      expect(tue.program?.id, 'mobility_menengah');

      // Jika offerRestDayMobility false, tidak menawarkan program mobilitas.
      final noMobilityPlan = plan.copyWith(offerRestDayMobility: false);
      final tueQuiet = dayPlanForDate(
        noMobilityPlan,
        monDone,
        DateTime(2026, 10, 6),
      );
      expect(tueQuiet.status, DayPlanStatus.restMobility);
      expect(tueQuiet.mobilityProgram, isNull);
      expect(tueQuiet.program, isNull);

      // Minggu 2 menerapkan progresi (@m2) pada hari latihan Rabu (Pull).
      final week2Wed = dayPlanForDate(plan, const [], DateTime(2026, 10, 14));
      expect(week2Wed.weekNumber, 2);
      expect(week2Wed.focus, BodyFocus.pull);
      expect(week2Wed.program?.id, 'pull_menengah@m2');
    });
  });

  group('plan_builder: flexible catch-up & scheduledDaysForRange', () {
    final monday = DateTime(2026, 10, 5); // Senin

    test('sesi terlewat muncul di hari istirahat lalu tuntas saat dikerjakan', () {
      final plan = TrainingPlan(
        startedOn: monday,
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5], // Sen (Push), Rab (Pull), Jum (Lower)
      );

      // Selasa 6 Okt: Senin (Push) belum dikerjakan dan belum dilewati.
      final tue = dayPlanForDate(plan, const [], DateTime(2026, 10, 6));
      expect(tue.status, DayPlanStatus.missedCatchUp);
      expect(tue.hasMissedCatchUp, isTrue);
      expect(tue.missedDate, monday);
      expect(tue.missedProgram?.id, 'push_pemula');
      expect(tue.mobilityProgram?.id, 'mobility_pemula');

      // Pengguna mengerjakan sesi Push tersebut di hari Selasa (catch-up).
      final afterCatchUp = [
        _session(DateTime(2026, 10, 6, 18), 'push_pemula'),
      ];
      final tueAfter = dayPlanForDate(
        plan,
        afterCatchUp,
        DateTime(2026, 10, 6),
      );
      expect(tueAfter.status, DayPlanStatus.completed);
      expect(tueAfter.hasMissedCatchUp, isFalse);

      // Rabu tetap berjalan sesuai jadwal aslinya (Pull), tidak bergeser!
      final wed = dayPlanForDate(plan, afterCatchUp, DateTime(2026, 10, 7));
      expect(wed.status, DayPlanStatus.workout);
      expect(wed.focus, BodyFocus.pull);
      expect(wed.program?.id, 'pull_pemula');
      expect(wed.hasMissedCatchUp, isFalse);
    });

    test('melewati sesi terlewat mengembalikan hari istirahat ke mobilitas', () async {
      final state = await _makeState({}, now: DateTime(2026, 10, 5, 8));
      await state.startPlan(
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
        offerRestDayMobility: true,
      );

      // Pindah ke Selasa 6 Okt tanpa mengerjakan Senin.
      final prefs = await SharedPreferences.getInstance();
      final tueState = AppState(
        prefs,
        clock: () => DateTime(2026, 10, 6, 9),
      );
      expect(tueState.todayDayPlan?.status, DayPlanStatus.missedCatchUp);
      expect(tueState.todayDayPlan?.missedDate, monday);

      await tueState.skipMissedPlanDay(monday);

      expect(tueState.plan!.isDateSkipped(monday), isTrue);
      expect(tueState.todayDayPlan?.status, DayPlanStatus.restMobility);
      expect(tueState.todayDayPlan?.hasMissedCatchUp, isFalse);
      expect(tueState.todayDayPlan?.mobilityProgram?.id, 'mobility_pemula');

      // Reload dari SharedPreferences tetap menyimpan skippedDates.
      final reloaded = AppState(
        prefs,
        clock: () => DateTime(2026, 10, 6, 10),
      );
      expect(reloaded.plan!.skippedDates, ['2026-10-05']);
      expect(reloaded.todayDayPlan?.status, DayPlanStatus.restMobility);
    });

    test('hari latihan tetap menampilkan sesi hari ini walau ada sesi terlewat', () {
      final plan = TrainingPlan(
        startedOn: monday,
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
      );

      // Rabu 7 Okt, Senin masih terlewat.
      final wed = dayPlanForDate(plan, const [], DateTime(2026, 10, 7));
      expect(wed.status, DayPlanStatus.workout);
      expect(wed.program?.id, 'pull_pemula');
      expect(wed.hasMissedCatchUp, isTrue);
      expect(wed.missedDate, monday);
      expect(wed.missedProgram?.id, 'push_pemula');
    });

    test('scheduledDaysForRange mengembalikan rentang lengkap siap kalender', () {
      final plan = TrainingPlan(
        startedOn: monday,
        level: Level.pemula,
        splitStyle: SplitStyle.upperLower,
        trainingDays: const [1, 2, 4, 5],
      );
      final sessions = [
        _session(DateTime(2026, 10, 5, 7), 'upper_pemula'),
      ];

      // Rentang dari Minggu sebelum mulai (4 Okt) s.d. Minggu akhir pekan 1 (11 Okt).
      final days = scheduledDaysForRange(
        plan,
        sessions,
        DateTime(2026, 10, 4),
        DateTime(2026, 10, 11),
        now: DateTime(2026, 10, 7), // Rabu (hari istirahat, Selasa terlewat)
      );

      expect(days, hasLength(8));
      expect(days[0].isOutsidePlan, isTrue); // 4 Okt sebelum mulai
      expect(days[1].status, DayPlanStatus.completed); // 5 Okt (Sen) selesai
      expect(days[2].status, DayPlanStatus.missedCatchUp); // 6 Okt (Sel) terlewat
      expect(days[3].status, DayPlanStatus.missedCatchUp); // 7 Okt (Rab = today)
      expect(days[3].missedDate, DateTime(2026, 10, 6));
      expect(days[4].status, DayPlanStatus.workout); // 8 Okt (Kam) mendatang
      expect(days[4].focus, BodyFocus.upper);
      expect(days[5].status, DayPlanStatus.workout); // 9 Okt (Jum) mendatang
      expect(days[5].focus, BodyFocus.lower);
      expect(days[6].status, DayPlanStatus.restMobility); // 10 Okt (Sab)
      expect(days[7].status, DayPlanStatus.restMobility); // 11 Okt (Min)
    });
  });

  group('Widget test: PlanScreen, ProgramsScreen & HomeScreen', () {
    testWidgets('PlanScreen: pilih split, validasi 2-6 hari, custom split & simpan', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState(
        {'weeklyTargetDays': 2},
        now: DateTime(2026, 10, 5, 8),
      );
      await tester.pumpWidget(_wrapApp(state, const PlanScreen()));
      await tester.pumpAndSettle();

      // Semua 5 gaya split tampil.
      for (final style in SplitStyle.values) {
        expect(find.text(style.label), findsOneWidget);
      }

      // Validasi minimal 2 hari: default 2 hari (Sel, Jum); ketuk Sel tidak menurunkan ke 1.
      await tester.scrollUntilVisible(
        find.text('Hari latihan'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Hari latihan')),
        alignment: 0.2,
      );
      await tester.pumpAndSettle();
      final selButton = find.descendant(
        of: find.byType(WorkinWeekdayPicker),
        matching: find.ancestor(
          of: find.text('Sel'),
          matching: find.byType(InkWell),
        ),
      );
      expect(tester.getSize(selButton).height, greaterThanOrEqualTo(44));
      await tester.tap(selButton);
      await tester.pumpAndSettle();
      expect(find.text('2 hari/minggu'), findsOneWidget);
      expect(find.textContaining('Minimal 2 hari'), findsOneWidget);

      // Tambah Senin sehingga menjadi 3 hari.
      await tester.tap(
        find.descendant(
          of: find.byType(WorkinWeekdayPicker),
          matching: find.text('Sen'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('3 hari/minggu'), findsOneWidget);

      // Pilih Custom Split → tampilkan pemetaan Fokus per hari.
      await tester.scrollUntilVisible(
        find.text('Custom Split'),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Custom Split'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom Split'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Senin'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Senin')),
        alignment: 0.3,
      );
      await tester.pumpAndSettle();
      expect(find.text('Fokus per hari'), findsOneWidget);

      // Ubah fokus Senin menjadi HIIT & Kardio.
      await tester.tap(find.text('Senin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('HIIT & Kardio').last);
      await tester.pumpAndSettle();

      // Mulai rencana 4 minggu (hanya 1 FilledButton primer).
      await tester.scrollUntilVisible(
        find.text('Mulai rencana 4 minggu'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Mulai rencana 4 minggu'));
      await tester.pumpAndSettle();
      expect(find.bySubtype<FilledButton>(), findsOneWidget);
      await tester.tap(find.text('Mulai rencana 4 minggu'));
      await tester.pumpAndSettle();

      expect(state.plan, isNotNull);
      expect(state.plan!.splitStyle, SplitStyle.custom);
      expect(state.plan!.trainingDays, [1, 2, 5]);
      expect(state.plan!.customDayFocus[1], BodyFocus.hiit);
      expect(find.text('Minggu 1 dari 4'), findsOneWidget);

      // Buka editor lagi via "Atur jadwal" dan simpan jadwal.
      await tester.tap(find.text('Atur jadwal'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Simpan jadwal'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Simpan jadwal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan jadwal'));
      await tester.pumpAndSettle();
      expect(find.text('Minggu 1 dari 4'), findsOneWidget);
    });

    testWidgets('ProgramsScreen: filter 8 kategori horizontal & mode gelap', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState({}, now: DateTime(2026, 10, 5, 8));
      await tester.pumpWidget(
        _wrapApp(state, const ProgramsScreen(), brightness: Brightness.dark),
      );
      await tester.pumpAndSettle();

      // Kartu Program 4 minggu & bagian Latihanku tetap ada.
      expect(find.text('Program 4 minggu'), findsOneWidget);
      expect(find.text('Latihanku'), findsOneWidget);

      // Semua 8 kategori BodyFocus tersedia di strip chip horizontal.
      for (final focus in BodyFocus.values) {
        final chip = find.widgetWithText(ChoiceChip, focus.label);
        expect(chip, findsOneWidget);
      }

      // Filter kategori Tarik → hanya menampilkan program Tarik.
      final pullChip = find.widgetWithText(ChoiceChip, BodyFocus.pull.label);
      await tester.ensureVisible(pullChip);
      await tester.pumpAndSettle();
      await tester.tap(pullChip);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tarik Pemula'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tarik Pemula'), findsOneWidget);
      expect(find.text('Dorong Pemula'), findsNothing);

      // Filter kategori Mobilitas → menampilkan Mobilitas Harian 12 Menit.
      final mobChip = find.widgetWithText(ChoiceChip, BodyFocus.mobility.label);
      await tester.ensureVisible(mobChip);
      await tester.pumpAndSettle();
      await tester.tap(mobChip);
      await tester.pumpAndSettle();
      expect(find.text('Mobilitas Harian 12 Menit'), findsOneWidget);
    });

    testWidgets('HomeScreen: hari latihan mengikuti jadwal split aktif', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState({}, now: DateTime(2026, 10, 5, 8));
      await state.startPlan(
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
      );

      await tester.pumpWidget(
        _wrapApp(state, HomeScreen(onSeeAllPrograms: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dorong Pemula'), findsOneWidget);
      expect(find.text('Dorong'), findsOneWidget);
      expect(find.text('Mulai latihan'), findsOneWidget);
      expect(find.bySubtype<FilledButton>(), findsOneWidget);
    });

    testWidgets('HomeScreen: hari istirahat menawarkan mobilitas secara tenang', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState({}, now: DateTime(2026, 10, 5, 8));
      await state.startPlan(
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
        offerRestDayMobility: true,
      );
      await state.addSession(_session(DateTime(2026, 10, 5, 9), 'push_pemula'));

      final prefs = await SharedPreferences.getInstance();
      final tueState = AppState(
        prefs,
        clock: () => DateTime(2026, 10, 6, 9), // Selasa = hari istirahat
      );

      await tester.pumpWidget(
        _wrapApp(
          tueState,
          HomeScreen(onSeeAllPrograms: () {}),
          brightness: Brightness.dark,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hari istirahat — Pemulihan aktif'), findsOneWidget);
      expect(find.text('Mobilitas Harian 12 Menit'), findsOneWidget);
      expect(find.text('Mulai mobilitas'), findsOneWidget);
      expect(find.bySubtype<FilledButton>(), findsOneWidget);
    });

    testWidgets('HomeScreen: catch-up terlewat bisa dilewati ke mobilitas', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState({}, now: DateTime(2026, 10, 5, 8));
      await state.startPlan(
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
        offerRestDayMobility: true,
      );

      // Selasa tanpa menyelesaikan Senin → tampil kartu catch-up.
      final prefs = await SharedPreferences.getInstance();
      final tueState = AppState(
        prefs,
        clock: () => DateTime(2026, 10, 6, 9),
      );

      await tester.pumpWidget(
        _wrapApp(tueState, HomeScreen(onSeeAllPrograms: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dorong Pemula'), findsOneWidget);
      expect(find.text('Kerjakan sekarang'), findsOneWidget);
      expect(find.text('Lewati sesi'), findsOneWidget);
      expect(find.bySubtype<FilledButton>(), findsOneWidget);

      // Tekan "Lewati sesi" → berubah mulus menjadi hari istirahat mobilitas.
      await tester.tap(find.text('Lewati sesi'));
      await tester.pumpAndSettle();

      expect(find.text('Hari istirahat — Pemulihan aktif'), findsOneWidget);
      expect(find.text('Mulai mobilitas'), findsOneWidget);
      expect(tueState.plan!.skippedDates, ['2026-10-05']);
    });

    testWidgets('HomeScreen: banner catch-up di hari latihan tetap 1 FilledButton', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState({}, now: DateTime(2026, 10, 5, 8));
      await state.startPlan(
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
      );

      // Rabu (hari latihan Pull) saat Senin (Push) terlewat.
      final prefs = await SharedPreferences.getInstance();
      final wedState = AppState(
        prefs,
        clock: () => DateTime(2026, 10, 7, 9),
      );

      await tester.pumpWidget(
        _wrapApp(wedState, HomeScreen(onSeeAllPrograms: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tarik Pemula'), findsOneWidget);
      expect(find.text('Mulai latihan'), findsOneWidget);
      expect(find.text('Kerjakan sekarang'), findsOneWidget);
      expect(find.text('Lewati sesi'), findsOneWidget);
      // Hanya 1 FilledButton dominan di layar (hero card).
      expect(find.bySubtype<FilledButton>(), findsOneWidget);
    });
  });
}
