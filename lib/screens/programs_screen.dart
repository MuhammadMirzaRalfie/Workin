import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/exercise_figure.dart';
import '../widgets/level_bars.dart';
import '../widgets/workin_ui.dart';
import 'custom_workout_screen.dart';
import 'plan_screen.dart';
import 'program_detail_screen.dart';

class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key});

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  /// null = semua.
  BodyFocus? _focus;
  Level? _level;
  bool _levelInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Awalnya tampilkan level pengguna; setelah itu ikuti pilihan filter.
    if (!_levelInitialized) {
      _level = AppScope.of(context).level;
      _levelInitialized = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final weight = state.weightKg ?? 60;
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final custom = state.customWorkouts;
    final programs =
        workoutPrograms
            .where((prog) => _focus == null || prog.focus == _focus)
            .where((prog) => _level == null || prog.level == _level)
            .toList();
    final groups = [
      for (final focus in BodyFocus.values)
        (focus, programs.where((prog) => prog.focus == focus).toList()),
    ].where((g) => g.$2.isNotEmpty).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Latihan')),
      body: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 32),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: _PlanCard(),
          ),
          const SizedBox(height: 24),
          WorkinSectionHeader(
            title: 'Latihanku',
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
            trailing: TextButton.icon(
              onPressed: () => openCustomWorkoutEditor(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Buat latihan'),
            ),
          ),
          if (custom.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _CustomCreatorCard(
                onTap: () => openCustomWorkoutEditor(context),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  for (var i = 0; i < custom.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _ProgramCard(
                      program: programFromCustom(custom[i]),
                      weightKg: weight,
                      showCategoryBadge: false,
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 26),
          WorkinSectionHeader(
            title: 'Pustaka',
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            trailing: Text(
              '${programs.length} program',
              style: textTheme.bodySmall,
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _FocusPillChip(
                  label: 'Semua',
                  selected: _focus == null,
                  onTap: () => setState(() => _focus = null),
                ),
                for (final focus in BodyFocus.values) ...[
                  const SizedBox(width: 8),
                  _FocusPillChip(
                    label: focus.label,
                    dotColor: p.focusColor(focus),
                    selected: _focus == focus,
                    onTap: () => setState(() => _focus = focus),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: WorkinPillSwitcher<Level?>(
              selected: _level,
              options: [
                const WorkinPillOption(value: null, label: 'Semua'),
                for (final level in Level.values)
                  WorkinPillOption(value: level, label: level.label),
              ],
              onSelected: (level) => setState(() => _level = level),
            ),
          ),
          if (programs.isEmpty)
            WorkinEmptyState(
              icon: Icons.filter_list_off_rounded,
              title: 'Belum ada program cocok',
              description:
                  'Belum ada program untuk kombinasi kategori dan level ini.',
              actionLabel: 'Reset filter',
              onAction:
                  () => setState(() {
                    _focus = null;
                    _level = null;
                  }),
            ),
          for (final (focus, list) in groups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: p.focusColor(focus),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      focus.label,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text('${list.length} program', style: textTheme.bodySmall),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  for (var i = 0; i < list.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _ProgramCard(
                      program: list[i],
                      weightKg: weight,
                      showCategoryBadge: false,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FocusPillChip extends StatelessWidget {
  const _FocusPillChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final Color? dotColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ChoiceChip(
      avatar:
          dotColor == null
              ? null
              : Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: selected ? p.onMatras : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: p.permukaan,
      selectedColor: p.matras,
      side: BorderSide(
        color: selected ? Colors.transparent : p.garis.withValues(alpha: 0.9),
      ),
      shape: const StadiumBorder(),
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: selected ? p.onMatras : p.tinta,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}

class _CustomCreatorCard extends StatelessWidget {
  const _CustomCreatorCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final radius = BorderRadius.circular(AppRadius.md);

    return CustomPaint(
      foregroundPainter: _DashedRoundedRectPainter(
        color: p.matrasTeks.withValues(alpha: isLight ? 0.36 : 0.44),
        radius: AppRadius.md,
        strokeWidth: 1.4,
      ),
      child: Material(
        color: p.matrasTeks.withValues(alpha: isLight ? 0.06 : 0.10),
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.matrasTeks.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color: p.matrasTeks,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '+ Susun latihan pertamamu',
                        style: textTheme.titleSmall?.copyWith(
                          color: p.matrasTeks,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pilih gerakan, atur repetisi, putaran & jeda sendiri.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: p.matrasTeks,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
    this.strokeWidth = 1.4,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round;

    const dashLength = 6.0;
    const gapLength = 4.5;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRoundedRectPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth;
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard({
    required this.program,
    required this.weightKg,
    required this.showCategoryBadge,
  });

  final WorkoutProgram program;
  final double weightKg;
  final bool showCategoryBadge;

  String? _primaryExerciseId() {
    for (final step in program.steps) {
      if (step.kind == StepKind.main && ExerciseFigure.hasPose(step.exercise.id)) {
        return step.exercise.id;
      }
    }
    for (final step in program.steps) {
      if (ExerciseFigure.hasPose(step.exercise.id)) {
        return step.exercise.id;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final focusColor = p.focusColor(program.focus);
    final heroExerciseId = _primaryExerciseId();

    return WorkinCard(
      padding: const EdgeInsets.all(12),
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProgramDetailScreen(program: program),
          ),
        );
      },
      child: Row(
        children: [
          Container(
            width: 56,
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: focusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                heroExerciseId != null
                    ? ExerciseFigure(
                      exerciseId: heroExerciseId,
                      animate: false,
                      color: focusColor,
                    )
                    : Icon(
                      Icons.fitness_center_rounded,
                      color: focusColor,
                      size: 24,
                    ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  program.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  program.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${program.totalMinutes} mnt · '
                      '±${formatNumber(program.estimateCalories(weightKg))} kkal',
                      style: textTheme.labelSmall?.copyWith(
                        color: p.tintaPudar,
                      ),
                    ),
                    if (showCategoryBadge)
                      WorkinCategoryPill.focus(
                        program.focus,
                        palette: p,
                        compact: true,
                      ),
                    if (!program.isCustom)
                      LevelBars(
                        level: program.level,
                        height: 12,
                        showLabel: true,
                        labelColor: p.tinta,
                      )
                    else
                      Text(
                        'Buatan sendiri',
                        style: textTheme.labelSmall?.copyWith(
                          color: p.matrasTeks,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.chevron_right_rounded,
            color: p.tintaPudar,
            size: 22,
          ),
        ],
      ),
    );
  }
}

/// Banner horizontal ramping Program 4 minggu beraksen `matrasDeep` + ring kecil.
class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    final status = AppScope.of(context).planStatus;
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;

    final double ratio =
        status == null || status.totalCount == 0
            ? 0
            : status.doneCount / status.totalCount;

    final String subtitle;
    if (status == null) {
      subtitle = 'Atur gaya split & hari latihan Sen–Min selama 4 minggu';
    } else if (status.isFinished) {
      subtitle =
          '${status.plan.splitStyle.label} · Selesai '
          '(${status.doneCount}/${status.totalCount} sesi)';
    } else {
      subtitle =
          '${status.plan.splitStyle.label} · Minggu ${status.currentWeek}/4 · '
          '${status.doneCount}/${status.totalCount} sesi';
    }

    return WorkinCard(
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      gradient: LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [p.matrasDeep, p.matras],
      ),
      onTap: () {
        HapticFeedback.lightImpact();
        openPlan(context);
      },
      child: Row(
        children: [
          if (status != null)
            WorkinProgressRing(
              progress: ratio,
              size: 46,
              strokeWidth: 4.5,
              color: p.kunyit,
              trackColor: p.onMatras.withValues(alpha: 0.20),
              semanticLabel: '${status.doneCount} dari ${status.totalCount} sesi',
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Text(
                    '${status.doneCount}/${status.totalCount}',
                    style: numeralStyle(13, color: p.onMatras),
                  ),
                ),
              ),
            )
          else
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.calendar_month_rounded,
                color: p.kunyit,
                size: 22,
              ),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Program 4 minggu',
                  style: textTheme.titleMedium?.copyWith(
                    color: p.onMatras,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: p.onMatras.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chevron_right_rounded,
              color: p.onMatras,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
