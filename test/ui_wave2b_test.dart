import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/data/workout_library.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/training_plan.dart';
import 'package:home_workout/screens/custom_workout_screen.dart';
import 'package:home_workout/screens/plan_screen.dart';
import 'package:home_workout/screens/program_detail_screen.dart';
import 'package:home_workout/screens/programs_screen.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:home_workout/widgets/workin_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show settle, usePhoneScreen;

Future<AppState> _makeState([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues({'weightKg': 68.0, ...prefs});
  return AppState(
    await SharedPreferences.getInstance(),
    clock: () => DateTime(2026, 10, 5, 8),
  );
}

Widget _wrap(
  AppState state,
  Widget child, {
  Brightness brightness = Brightness.light,
}) {
  return AppScope(
    state: state,
    child: MaterialApp(theme: buildAppTheme(brightness), home: child),
  );
}

void main() {
  group('Wave 2B: ProgramsScreen', () {
    testWidgets('creator card kosong, pill switcher level & banner 4 minggu', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState();
      await state.startPlan(
        level: Level.pemula,
        splitStyle: SplitStyle.upperLower,
        trainingDays: const [1, 2, 4, 5],
      );

      await tester.pumpWidget(_wrap(state, const ProgramsScreen()));
      await tester.pumpAndSettle();

      // Banner Program 4 minggu dengan WorkinProgressRing.
      expect(find.text('Program 4 minggu'), findsOneWidget);
      expect(find.byType(WorkinProgressRing), findsOneWidget);

      // Creator card saat Latihanku kosong.
      expect(find.text('+ Susun latihan pertamamu'), findsOneWidget);

      // Level filter memakai WorkinPillSwitcher (bukan SegmentedButton).
      expect(find.byType(WorkinPillSwitcher<Level?>), findsOneWidget);
      expect(find.byType(SegmentedButton<Level?>), findsNothing);

      // Tidak ada ikon jurnal / sitasi panjang di daftar pustaka.
      expect(find.byIcon(Icons.menu_book_outlined), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Wave 2B: ProgramDetailScreen', () {
    testWidgets(
      'hero KPI, preview modal gerakan + variasi & accordion dasar ilmiah',
      (tester) async {
        usePhoneScreen(tester);
        final state = await _makeState();
        final program = programById('push_menengah')!;

        await tester.pumpWidget(
          _wrap(
            state,
            ProgramDetailScreen(program: program),
            brightness: Brightness.dark,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(WorkinCategoryPill), findsOneWidget);
        expect(find.byType(WorkinActionBar), findsOneWidget);
        expect(find.text('Mulai latihan'), findsOneWidget);

        // Accordion Dasar ilmiah awalnya terlipat; dibuka menampilkan Cara pakai & Rujukan.
        await tester.scrollUntilVisible(
          find.text('Dasar ilmiah'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Dasar ilmiah'), findsOneWidget);
        expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget);

        await tester.tap(find.text('Dasar ilmiah'));
        await tester.pumpAndSettle();
        expect(find.text('Cara pakai'), findsOneWidget);
        expect(find.text('Rujukan'), findsOneWidget);

        // Ketuk baris gerakan → buka preview bottom sheet dengan variasi.
        await tester.scrollUntilVisible(
          find.text('Push-up'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Push-up'));
        await settle(tester);

        expect(find.text('CARA MELAKUKAN'), findsOneWidget);
        expect(find.text('Variasi gerakan'), findsOneWidget);
        expect(find.text('LEBIH RINGAN'), findsOneWidget);
        expect(find.text('LEBIH BERAT'), findsOneWidget);

        // Tutup modal sebelum akhir tes agar animasi berhenti bersih.
        Navigator.of(tester.element(find.text('CARA MELAKUKAN'))).pop();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Wave 2B: PlanScreen', () {
    testWidgets(
      'editor sticky WorkinActionBar + visual split card & jadwal hero ring + minggu kolaps',
      (tester) async {
        usePhoneScreen(tester);
        final state = await _makeState({'weeklyTargetDays': 4});

        await tester.pumpWidget(
          _wrap(state, const PlanScreen(), brightness: Brightness.dark),
        );
        await tester.pumpAndSettle();

        // Sticky WorkinActionBar + live summary tanpa perlu scroll.
        expect(find.byType(WorkinActionBar), findsOneWidget);
        expect(find.text('Mulai rencana 4 minggu'), findsOneWidget);
        expect(find.byType(WorkinWeekdayPicker), findsOneWidget);
        expect(find.byIcon(Icons.radio_button_checked), findsNothing);

        // Mulai rencana → tampil Hero Progress Card dengan WorkinProgressRing.
        await tester.tap(find.text('Mulai rencana 4 minggu'));
        await tester.pumpAndSettle();

        expect(find.byType(WorkinProgressRing), findsOneWidget);
        expect(find.text('0%'), findsOneWidget);
        expect(find.text('Atur jadwal'), findsOneWidget);
        expect(find.text('Aktif'), findsOneWidget);

        // Minggu 2 bisa di-expand lewat ketukan header.
        await tester.scrollUntilVisible(
          find.text('Minggu 2'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Minggu 2'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Wave 2B: CustomWorkoutScreen', () {
    testWidgets(
      'search, filter kategori & multi-select picker, drag handle & switcher Reps/Detik',
      (tester) async {
        usePhoneScreen(tester);
        final state = await _makeState();

        await tester.pumpWidget(_wrap(state, const CustomWorkoutScreen()));
        await tester.pumpAndSettle();

        expect(find.byType(WorkinActionBar), findsOneWidget);
        expect(find.text('Simpan'), findsOneWidget);

        // Buka picker → cari "Push-up", centang 2 gerakan (multi-select).
        await tester.tap(find.text('Tambah gerakan'));
        await tester.pumpAndSettle();

        expect(find.text('Cari gerakan...'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Cari gerakan...'),
          'Push-up',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.bySemanticsLabel('Pilih Wall Push-up'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Pilih Wall Push-up'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.bySemanticsLabel('Pilih Incline Push-up'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Pilih Incline Push-up'));
        await tester.pumpAndSettle();

        expect(find.text('Tambahkan 2 gerakan'), findsOneWidget);
        await tester.tap(find.text('Tambahkan 2 gerakan'));
        await tester.pumpAndSettle();

        // Kedua gerakan tampil dengan drag indicator & compact Reps/Detik switcher.
        expect(find.text('Wall Push-up'), findsOneWidget);
        expect(find.text('Incline Push-up'), findsOneWidget);
        expect(find.byIcon(Icons.drag_indicator_rounded), findsNWidgets(2));
        expect(find.byType(WorkinPillSwitcher<bool>), findsNWidgets(2));

        // Ubah gerakan pertama dari Reps ke Detik.
        await tester.tap(find.text('Detik').first);
        await tester.pumpAndSettle();
        expect(find.text('detik'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
