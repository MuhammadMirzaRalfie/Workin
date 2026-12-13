import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/data/workout_library.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/training_plan.dart';
import 'package:home_workout/models/workout_session.dart';
import 'package:home_workout/screens/home_screen.dart';
import 'package:home_workout/screens/onboarding_screen.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:home_workout/widgets/exercise_figure.dart';
import 'package:home_workout/widgets/profile_form.dart';
import 'package:home_workout/widgets/workin_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show usePhoneScreen;

Future<AppState> _makeState(
  Map<String, Object> prefs, {
  required DateTime now,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  return AppState(
    await SharedPreferences.getInstance(),
    clock: () => now,
  );
}

Widget _wrapApp(
  AppState state,
  Widget child, {
  Brightness brightness = Brightness.light,
}) {
  return AppScope(
    state: state,
    child: MaterialApp(
      theme: buildAppTheme(brightness),
      home: child,
    ),
  );
}

void main() {
  group('Wave 2A: OnboardingScreen & ProfileForm', () {
    testWidgets(
      'Onboarding menampilkan brand mark, badge fakta, figur, sticky WorkinActionBar, dan tanpa RadioListTile/ChoiceChip',
      (tester) async {
        usePhoneScreen(tester);
        final state = await _makeState({}, now: DateTime(2026, 10, 22, 9));

        await tester.pumpWidget(_wrapApp(state, const OnboardingScreen()));
        await tester.pumpAndSettle();

        expect(find.byType(WorkinBrandMark), findsOneWidget);
        expect(find.text('Workin'), findsOneWidget);
        expect(
          find.text('${workoutPrograms.length} program · 100% offline'),
          findsOneWidget,
        );
        expect(find.text('Olahraga di rumah, tanpa alat.'), findsOneWidget);
        expect(find.byType(ExerciseFigure), findsOneWidget);
        expect(find.byType(WorkinActionBar), findsOneWidget);
        expect(find.byType(RadioListTile<Level>), findsNothing);
        expect(find.byType(ChoiceChip), findsNothing);

        // Quick-adjust -1 / +1 kg mengisi dan mengubah angka berat badan.
        await tester.tap(find.byTooltip('Tambah 1 kg'));
        await tester.pump();
        expect(find.text('61'), findsOneWidget);
        await tester.tap(find.byTooltip('Kurangi 1 kg'));
        await tester.pump();
        expect(find.text('60'), findsOneWidget);

        // Pilih level Menengah lewat athletic card.
        await tester.ensureVisible(find.text('Menengah'));
        await tester.tap(find.text('Menengah'));
        await tester.pumpAndSettle();

        // Pilih target 5 hari per minggu di 1 baris sejajar 1..7.
        await tester.ensureVisible(find.text('5'));
        await tester.tap(find.text('5'));
        await tester.pumpAndSettle();
        expect(find.text('5 hari per minggu'), findsOneWidget);
        expect(find.text('Menengah · 5 hari per minggu'), findsOneWidget);

        // Simpan lewat sticky CTA di WorkinActionBar.
        await tester.tap(find.text('Mulai'));
        await tester.pumpAndSettle();

        expect(state.weightKg, 60);
        expect(state.level, Level.menengah);
        expect(state.weeklyTargetDays, 5);
      },
    );

    testWidgets(
      'ProfileForm di Settings menampilkan tombol primer inline (mode gelap)',
      (tester) async {
        usePhoneScreen(tester);
        final state = await _makeState(
          {'weightKg': 72.0, 'weeklyTargetDays': 4},
          now: DateTime(2026, 10, 22, 9),
        );
        var saved = false;

        await tester.pumpWidget(
          _wrapApp(
            state,
            Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ProfileForm(
                  submitLabel: 'Simpan',
                  onSaved: () => saved = true,
                ),
              ),
            ),
            brightness: Brightness.dark,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(WorkinActionBar), findsNothing);
        expect(find.text('4 hari per minggu'), findsOneWidget);

        await tester.ensureVisible(find.text('Simpan'));
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(saved, isTrue);
        expect(state.weightKg, 72);
      },
    );
  });

  group('Wave 2A: HomeScreen atletis', () {
    testWidgets(
      'Header streak pill + progress ring, hero card dengan ExerciseFigure, quick tiles, KPI bento & weekly card',
      (tester) async {
        usePhoneScreen(tester);
        final now = DateTime(2026, 10, 22, 9); // Kamis
        final state = await _makeState(
          {'weightKg': 68.0, 'weeklyTargetDays': 4},
          now: now,
        );
        await state.addSession(
          WorkoutSession(
            id: 's1',
            programId: 'push_pemula',
            programName: 'Dorong Pemula',
            startedAt: DateTime(2026, 10, 21, 8),
            durationSeconds: 900,
            calories: 82,
            exercisesDone: 8,
            focus: BodyFocus.push,
          ),
        );

        await tester.pumpWidget(
          _wrapApp(
            state,
            Scaffold(body: HomeScreen(onSeeAllPrograms: () {})),
          ),
        );
        await tester.pumpAndSettle();

        // Header atletis: tanggal, sapaan, streak pill & mini progress ring.
        expect(find.text('Kamis, 22 Okt'), findsOneWidget);
        expect(find.text('Siap gerak?'), findsOneWidget);
        expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
        expect(find.byType(WorkinProgressRing), findsOneWidget);
        expect(find.text('1/4'), findsOneWidget);

        // Hero card: ExerciseFigure + Detail affordance + 1 FilledButton dominan.
        expect(find.byType(ExerciseFigure), findsOneWidget);
        expect(find.text('Detail'), findsOneWidget);
        expect(find.bySubtype<FilledButton>(), findsOneWidget);

        // 2-column quick action tiles menggantikan TextButton telanjang.
        expect(find.text('Pilih latihan lain'), findsOneWidget);
        expect(find.text('Ikuti program 4 minggu'), findsOneWidget);

        // KPI Bento 2-kolom & WeeklyBarChart di dalam WorkinCard.
        await tester.scrollUntilVisible(
          find.byType(WorkinSectionHeader),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Hari ini'), findsOneWidget);
        expect(find.text('Minggu ini'), findsOneWidget);
        expect(find.byType(WorkinSectionHeader), findsOneWidget);
        expect(
          find.text('1 dari 4 hari target minggu ini'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Hero catch-up hanya 1 CTA primer + 1 baris aksi ringan (tanpa 3 tombol full-width) dan mode gelap rapi',
      (tester) async {
        usePhoneScreen(tester);
        final state = await _makeState(
          {'weightKg': 68.0},
          now: DateTime(2026, 10, 5, 8),
        );
        await state.startPlan(
          level: Level.pemula,
          splitStyle: SplitStyle.pushPullLegs,
          trainingDays: const [1, 3, 5],
          offerRestDayMobility: true,
        );

        final prefs = await SharedPreferences.getInstance();
        final tueState = AppState(
          prefs,
          clock: () => DateTime(2026, 10, 6, 9),
        );

        await tester.pumpWidget(
          _wrapApp(
            tueState,
            Scaffold(body: HomeScreen(onSeeAllPrograms: () {})),
            brightness: Brightness.dark,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySubtype<FilledButton>(), findsOneWidget);
        expect(find.bySubtype<OutlinedButton>(), findsNothing);
        expect(find.text('Kerjakan sekarang'), findsOneWidget);
        expect(find.text('Lewati sesi'), findsOneWidget);
        expect(find.byType(ExerciseFigure), findsOneWidget);
      },
    );
  });
}
