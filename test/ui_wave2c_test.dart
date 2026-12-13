import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/data/workout_library.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/training_plan.dart';
import 'package:home_workout/models/workout_session.dart';
import 'package:home_workout/screens/calendar_screen.dart';
import 'package:home_workout/screens/progress_screen.dart';
import 'package:home_workout/screens/settings_screen.dart';
import 'package:home_workout/screens/workout_player_screen.dart';
import 'package:home_workout/screens/workout_summary_screen.dart';
import 'package:home_workout/services/calendar_export.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:home_workout/widgets/weekly_bar_chart.dart';
import 'package:home_workout/widgets/workin_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show settle, usePhoneScreen;

class _NoopCalendarExporter implements CalendarExporter {
  const _NoopCalendarExporter();

  @override
  Future<bool> insertToDeviceCalendar(CalendarExportEvent event) async => false;

  @override
  Future<bool> shareIcsContent({
    required String icsContent,
    required String fileName,
    required String subject,
  }) async => true;
}

Future<AppState> _makeState(
  DateTime now, {
  Map<String, Object> extraPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues({'weightKg': 70.0, ...extraPrefs});
  return AppState(
    await SharedPreferences.getInstance(),
    clock: () => now,
  );
}

void main() {
  testWidgets('CalendarScreen: swipe bulan, legenda lengkap, empty state, tanpa RFC 5545', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final now = DateTime(2026, 10, 7, 9); // Rabu
    final state = await _makeState(now);
    await state.startPlan(
      level: Level.pemula,
      splitStyle: SplitStyle.pushPullLegs,
      trainingDays: const [1, 3, 5],
    );
    await state.addSession(
      WorkoutSession(
        id: 's1',
        programId: 'full_pemula',
        programName: 'Seluruh Tubuh Pemula',
        startedAt: DateTime(2026, 10, 5, 7, 30),
        durationSeconds: 900,
        calories: 80,
        exercisesDone: 8,
        focus: BodyFocus.fullBody,
      ),
    );

    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const CalendarScreen(exporter: _NoopCalendarExporter()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Legenda lengkap mencakup seluruh status.
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Terjadwal'), findsOneWidget);
    expect(find.text('Mobilitas'), findsOneWidget);
    expect(find.text('Terlewat'), findsOneWidget);
    expect(find.text('Hari ini'), findsWidgets);

    // Swipe kiri berpindah ke bulan berikutnya (November 2026).
    await tester.fling(find.byType(WorkinCard).first, const Offset(-260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);

    // Swipe kanan kembali ke Oktober 2026.
    await tester.fling(find.byType(WorkinCard).first, const Offset(260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('Oktober 2026'), findsOneWidget);

    // Ketuk tanggal kosong di masa lalu -> tampil WorkinEmptyState.
    await tester.tap(find.bySemanticsLabel(RegExp('^Kamis, 1 Okt,')));
    await tester.pumpAndSettle();
    expect(find.byType(WorkinEmptyState), findsOneWidget);

    // Ekspor jadwal 4 minggu -> teks sheet memakai "format kalender .ics", bukan RFC 5545.
    await tester.tap(find.text('Ekspor jadwal'));
    await tester.pumpAndSettle();
    expect(find.textContaining('format kalender .ics'), findsOneWidget);
    expect(find.textContaining('RFC 5545'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProgressScreen, SettingsScreen & WeightSection: nol SegmentedButton, riwayat bisa diketuk, trend pill berat', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final now = DateTime(2026, 12, 13, 18);
    final state = await _makeState(
      now,
      extraPrefs: {
        'weightLog': jsonEncode([
          {'date': '2026-12-01T00:00:00.000', 'kg': 70.0},
        ]),
      },
    );
    await state.logWeight(68.3);
    await state.addSession(
      WorkoutSession(
        id: 'ses-1',
        programId: 'push_menengah',
        programName: 'Dorong Menengah',
        startedAt: DateTime(2026, 12, 13, 8),
        durationSeconds: 1000,
        calories: 92,
        exercisesDone: 10,
        focus: BodyFocus.push,
        effort: Effort.pas,
        records: const [
          ExerciseRecord(
            exerciseId: 'push_up',
            exerciseName: 'Push-up',
            actualReps: 16,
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
    await tester.pumpAndSettle();

    // Nol SegmentedButton Material 3 di ProgressScreen.
    expect(find.bySubtype<SegmentedButton>(), findsNothing);
    expect(find.byType(WorkinPillSwitcher<ActivityMetric>), findsOneWidget);

    // Ringkasan kategori yang belum terlatih dalam 1 baris callout.
    expect(find.textContaining('Belum terlatih:'), findsOneWidget);

    // Trend pill berat badan (-1,7 kg).
    expect(find.text('↓ 1,7 kg'), findsOneWidget);

    // Bottom sheet catat berat badan punya tombol cepat -0,1 / +0,1.
    await tester.ensureVisible(find.text('Catat berat'));
    await tester.tap(find.text('Catat berat'));
    await tester.pumpAndSettle();
    expect(find.text('-0,1'), findsOneWidget);
    expect(find.text('+0,1'), findsOneWidget);
    await tester.tap(find.text('+0,1'));
    await tester.pump();
    expect(find.text('68,4'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    // Ketuk baris riwayat sesi -> buka bottom sheet detail sesi + PR.
    await tester.ensureVisible(find.text('Dorong Menengah'));
    await tester.tap(find.text('Dorong Menengah'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan gerakan'), findsOneWidget);
    expect(find.text('×16'), findsWidgets);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Ketuk Pengaturan -> pindah ke SettingsScreen penuh dengan WorkinWeekdayPicker & nol SegmentedButton.
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.bySubtype<SegmentedButton>(), findsNothing);
    expect(find.byType(WorkinPillSwitcher<ThemeMode>), findsOneWidget);

    await tester.tap(find.text('Pengingat latihan'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkinWeekdayPicker), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('WorkoutPlayerScreen & WorkoutSummaryScreen: 1 tombol jeda + overlay jeda + 3 kartu usaha', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final now = DateTime(2026, 12, 13, 18);
    final state = await _makeState(now);
    const program = WorkoutProgram(
      id: 'p_timed',
      name: 'Tes Planks',
      level: Level.pemula,
      focus: BodyFocus.core,
      description: '-',
      source: WorkoutSource(
        origin: 'Tes',
        citation: '-',
        summary: '-',
        schedule: '-',
      ),
      restSeconds: 0,
      steps: [WorkoutStep(Exercises.plank, 30)],
    );

    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.dark),
          home: const WorkoutPlayerScreen(program: program),
        ),
      ),
    );
    await settle(tester);

    // Fase berwaktu memakai WorkinProgressRing & hanya 1 tombol Jeda.
    expect(find.byType(WorkinProgressRing), findsOneWidget);
    expect(find.byTooltip('Jeda'), findsOneWidget);

    // Lewati bersiap ke Plank berwaktu -> tetap hanya 1 tombol Jeda (tanpa duplikasi).
    await tester.tap(find.text('Mulai'));
    await tester.pump();
    expect(find.byTooltip('Jeda'), findsOneWidget);
    expect(find.text('Jeda'), findsNothing);

    // Ketuk Jeda -> tampil full-screen Pause Overlay.
    await tester.tap(find.byTooltip('Jeda'));
    await tester.pump();
    expect(find.text('Dijeda'), findsOneWidget);
    expect(find.text('Lanjutkan'), findsOneWidget);
    expect(find.text('Akhiri sesi'), findsOneWidget);

    // Ketuk Lanjutkan -> overlay tertutup.
    await tester.tap(find.text('Lanjutkan'));
    await tester.pump();
    expect(find.text('Dijeda'), findsNothing);

    // Uji WorkoutSummaryScreen: 3 kartu taktil usaha, nol SegmentedButton, ring hero & streak badge.
    final session = WorkoutSession(
      id: 'sum-1',
      programId: 'p_timed',
      programName: 'Tes Planks',
      startedAt: now,
      durationSeconds: 300,
      calories: 32,
      exercisesDone: 1,
      focus: BodyFocus.core,
    );
    await state.addSession(session);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: WorkoutSummaryScreen(session: session, totalExercises: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySubtype<SegmentedButton>(), findsNothing);
    expect(find.byType(WorkinProgressRing), findsOneWidget);
    expect(find.text('Streak 1 hari aktif'), findsOneWidget);
    expect(find.text('Terlalu ringan'), findsOneWidget);
    expect(find.text('Pas'), findsOneWidget);
    expect(find.text('Terlalu berat'), findsOneWidget);

    // Ketuk Pas -> pilih, ketuk lagi -> batal pilih.
    await tester.tap(find.text('Pas'));
    await tester.pumpAndSettle();
    expect(state.sessions.first.effort, Effort.pas);
    await tester.tap(find.text('Pas'));
    await tester.pumpAndSettle();
    expect(state.sessions.first.effort, isNull);
    expect(tester.takeException(), isNull);
  });
}
