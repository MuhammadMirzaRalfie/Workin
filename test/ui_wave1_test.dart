import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/weight_entry.dart';
import 'package:home_workout/services/progression.dart';
import 'package:home_workout/services/stats.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:home_workout/widgets/exercise_figure.dart';
import 'package:home_workout/widgets/level_advice_card.dart';
import 'package:home_workout/widgets/level_bars.dart';
import 'package:home_workout/widgets/metric.dart';
import 'package:home_workout/widgets/weekly_bar_chart.dart';
import 'package:home_workout/widgets/weight_chart.dart';
import 'package:home_workout/widgets/workin_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Theme & AppPalette Wave 1', () {
    test('copyWith dan lerp memproses seluruh token baru dengan benar', () {
      final copied = AppPalette.light.copyWith(
        permukaanTinggi: const Color(0xFF123456),
        matrasDeep: const Color(0xFF654321),
        bahaya: const Color(0xFFAA0000),
      );
      expect(copied.permukaanTinggi, const Color(0xFF123456));
      expect(copied.matrasDeep, const Color(0xFF654321));
      expect(copied.bahaya, const Color(0xFFAA0000));
      expect(copied.latar, AppPalette.light.latar);

      final mid = AppPalette.light.lerp(AppPalette.dark, 0.5);
      expect(
        mid.permukaanTinggi,
        Color.lerp(
          AppPalette.light.permukaanTinggi,
          AppPalette.dark.permukaanTinggi,
          0.5,
        ),
      );
      expect(
        mid.matrasDeep,
        Color.lerp(AppPalette.light.matrasDeep, AppPalette.dark.matrasDeep, 0.5),
      );
      expect(
        mid.bahaya,
        Color.lerp(AppPalette.light.bahaya, AppPalette.dark.bahaya, 0.5),
      );
    });

    test('onAir putih & kontras WCAG AA terhadap air di mode terang & gelap', () {
      expect(AppPalette.light.onAir, const Color(0xFFFFFFFF));
      expect(AppPalette.dark.onAir, const Color(0xFFFFFFFF));
      expect(
        _contrastRatio(AppPalette.light.onAir, AppPalette.light.air),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppPalette.dark.onAir, AppPalette.dark.air),
        greaterThanOrEqualTo(4.2),
      );
    });

    test('buildAppTheme mengatur komponen global dan tipografi baru', () {
      for (final brightness in Brightness.values) {
        final theme = buildAppTheme(brightness);
        final p = theme.extension<AppPalette>()!;
        expect(theme.colorScheme.surfaceContainerLowest, p.permukaan);
        expect(theme.colorScheme.surfaceContainerLow, p.latar);
        expect(theme.colorScheme.surfaceContainer, p.permukaanTinggi);
        expect(theme.colorScheme.surfaceContainerHighest, p.garis);
        expect(theme.textTheme.displaySmall?.fontSize, 34);
        expect(theme.bottomSheetTheme.showDragHandle, isTrue);
        expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
        expect(theme.cardTheme.color, p.permukaan);
        expect(theme.dialogTheme.backgroundColor, p.permukaan);
      }
    });
  });

  group('Komponen Workin UI & widget inti (360dp terang & gelap)', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'semua komponen Workin UI & widget inti tampil rapi (${brightness.name})',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          SharedPreferences.setMockInitialValues({'weightKg': 65.0});
          final prefs = await SharedPreferences.getInstance();
          final state = AppState(prefs);

          var switcherVal = 'mingguan';
          final selectedDays = {1, 3, 5};
          var emptyTapped = false;

          await tester.pumpWidget(
            AppScope(
              state: state,
              child: MaterialApp(
                theme: buildAppTheme(brightness),
                home: StatefulBuilder(
                  builder:
                      (context, setState) => Scaffold(
                        bottomNavigationBar: WorkinActionBar(
                          summaryText: '3 hari/mgg · Full Body',
                          child: FilledButton(
                            onPressed: () {},
                            child: const Text('Simpan'),
                          ),
                        ),
                        body: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            const WorkinBrandMark(showWordmark: true),
                            const SizedBox(height: 12),
                            WorkinSectionHeader(
                              title: 'Tren aktivitas',
                              subtitle: '7 hari terakhir',
                              trailing: WorkinPillSwitcher<String>(
                                compact: true,
                                selected: switcherVal,
                                onSelected:
                                    (v) => setState(() => switcherVal = v),
                                options: const [
                                  WorkinPillOption(
                                    value: 'mingguan',
                                    label: 'Mingguan',
                                  ),
                                  WorkinPillOption(
                                    value: 'bulanan',
                                    label: 'Bulanan',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            WorkinCard(
                              onTap: () {},
                              child: Row(
                                children: [
                                  const WorkinProgressRing(
                                    progress: 0.65,
                                    child: Text('65%'),
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: WorkinCategoryPill.focus(
                                      BodyFocus.push,
                                      palette: context.palette,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const LevelBars(
                                    level: Level.menengah,
                                    showLabel: true,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            WorkinWeekdayPicker(
                              selectedDays: selectedDays,
                              onToggleDay:
                                  (d) => setState(() {
                                    if (!selectedDays.remove(d)) {
                                      selectedDays.add(d);
                                    }
                                  }),
                            ),
                            const SizedBox(height: 12),
                            const LevelAdviceCard(
                              advice: LevelAdvice(Level.menengah, up: true),
                            ),
                            const SizedBox(height: 12),
                            const Metric(
                              value: '180',
                              unit: 'kkal',
                              label: 'Kalori',
                              icon: Icons.local_fire_department_rounded,
                            ),
                            const SizedBox(height: 12),
                            const Row(
                              children: [
                                SizedBox(
                                  width: 120,
                                  height: 100,
                                  child: ExerciseFigure(
                                    exerciseId: 'push_up',
                                    animate: false,
                                  ),
                                ),
                                SizedBox(
                                  width: 120,
                                  height: 100,
                                  child: ExerciseFigure(
                                    exerciseId: 'jumping_jacks',
                                    animate: false,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            WeeklyBarChart(
                              todayIndex: 2,
                              days: const [
                                ActivityTotal(sessions: 1, seconds: 900, calories: 120),
                                ActivityTotal.zero,
                                ActivityTotal(sessions: 2, seconds: 1500, calories: 210),
                                ActivityTotal.zero,
                                ActivityTotal(sessions: 1, seconds: 720, calories: 95),
                                ActivityTotal.zero,
                                ActivityTotal.zero,
                              ],
                            ),
                            const SizedBox(height: 12),
                            WeightChart(
                              entries: [
                                WeightEntry(DateTime(2026, 10, 1), 70.0),
                                WeightEntry(DateTime(2026, 10, 8), 69.2),
                                WeightEntry(DateTime(2026, 10, 15), 68.5),
                              ],
                            ),
                            const SizedBox(height: 12),
                            WorkinEmptyState(
                              icon: Icons.fitness_center_rounded,
                              title: 'Belum ada latihan',
                              description: 'Pilih program pertamamu hari ini.',
                              actionLabel: 'Lihat program',
                              onAction: () => emptyTapped = true,
                            ),
                          ],
                        ),
                      ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Interaksi WorkinPillSwitcher
          await tester.tap(find.text('Bulanan'));
          await tester.pumpAndSettle();
          expect(switcherVal, 'bulanan');

          // Interaksi WorkinWeekdayPicker
          await tester.tap(find.text('Sel'));
          await tester.pumpAndSettle();
          expect(selectedDays.contains(2), isTrue);

          // Interaksi ActivityBarChart tooltip
          await tester.scrollUntilVisible(find.text('R'), 200);
          await tester.tap(find.text('R'));
          await tester.pumpAndSettle();
          expect(find.text('Rab: 210 kkal'), findsOneWidget);

          // Interaksi WeightChart scrub
          await tester.scrollUntilVisible(find.byType(WeightChart), 200);
          await tester.drag(find.byType(WeightChart), const Offset(-40, 0));
          await tester.pumpAndSettle();

          // Interaksi WorkinEmptyState
          await tester.scrollUntilVisible(find.text('Lihat program'), 200);
          await tester.tap(find.text('Lihat program'));
          await tester.pumpAndSettle();
          expect(emptyTapped, isTrue);

          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
