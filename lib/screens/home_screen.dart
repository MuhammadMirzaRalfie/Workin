import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/exercise.dart';
import '../services/plan_builder.dart';
import '../services/stats.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/exercise_figure.dart';
import '../widgets/level_advice_card.dart';
import '../widgets/level_bars.dart';
import '../widgets/metric.dart';
import '../widgets/weekly_bar_chart.dart';
import '../widgets/workin_ui.dart';
import 'plan_screen.dart';
import 'program_detail_screen.dart';
import 'workout_player_screen.dart';

String? _primaryExerciseId(WorkoutProgram program) {
  for (final step in program.steps) {
    if (ExerciseFigure.hasPose(step.exercise.id)) return step.exercise.id;
  }
  for (final step in program.warmUp) {
    if (ExerciseFigure.hasPose(step.exercise.id)) return step.exercise.id;
  }
  for (final step in program.coolDown) {
    if (ExerciseFigure.hasPose(step.exercise.id)) return step.exercise.id;
  }
  return null;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSeeAllPrograms});

  final VoidCallback onSeeAllPrograms;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final today = state.today;
    final week = state.thisWeek;
    final advice = state.levelAdvice;
    final plan = state.planStatus;
    final dayPlan = state.todayDayPlan;
    final weightKg = state.weightKg ?? 60;
    final streak = computeStreak(state.sessions, state.now, plan: state.plan);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final weeklyTarget = state.weeklyTargetDays;
    final activeDays = state.activeDaysThisWeek;
    final weeklyProgress =
        weeklyTarget > 0 ? (activeDays / weeklyTarget).clamp(0.0, 1.0) : 0.0;

    final String heading;
    if (state.workedOutToday) {
      heading = 'Mantap, sudah gerak hari ini';
    } else if (dayPlan != null &&
        dayPlan.status == DayPlanStatus.restMobility) {
      heading = 'Waktunya pulih';
    } else {
      heading = 'Siap gerak?';
    }

    final showSeparateCatchUpBanner =
        dayPlan != null &&
        dayPlan.hasMissedCatchUp &&
        dayPlan.status != DayPlanStatus.missedCatchUp;

    final planActionLabel =
        plan == null
            ? 'Ikuti program 4 minggu'
            : plan.isFinished
            ? 'Program 4 minggu selesai'
            : 'Jadwal 4 minggu';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          // Header atletis: tanggal & sapaan kiri, streak pill & mini ring kanan.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatDayDate(state.now),
                      style: kickerStyle(context),
                    ),
                    const SizedBox(height: 4),
                    Text(heading, style: textTheme.headlineMedium),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StreakPill(
                    streakDays: streak.currentStreak,
                    activeToday: streak.activeToday,
                  ),
                  const SizedBox(width: 8),
                  WorkinProgressRing(
                    progress: weeklyProgress,
                    size: 44,
                    strokeWidth: 4.5,
                    color:
                        activeDays >= weeklyTarget && weeklyTarget > 0
                            ? p.kunyit
                            : p.matrasTeks,
                    trackColor: p.garis,
                    semanticLabel:
                        '$activeDays dari $weeklyTarget hari target minggu ini',
                    child: Text(
                      '$activeDays/$weeklyTarget',
                      style: numeralStyle(13.5, color: p.tinta),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (advice != null) ...[
            LevelAdviceCard(advice: advice),
            const SizedBox(height: 16),
          ],
          if (showSeparateCatchUpBanner) ...[
            _MissedCatchUpBanner(
              missedDate: dayPlan.missedDate!,
              program: dayPlan.missedProgram!,
              onStart: () => startWorkout(context, dayPlan.missedProgram!),
              onSkip:
                  () => AppScope.read(
                    context,
                  ).skipMissedPlanDay(dayPlan.missedDate!),
            ),
            const SizedBox(height: 14),
          ],
          AnimatedSwitcher(
            duration:
                disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            child: _buildHeroCard(
              context: context,
              state: state,
              plan: plan,
              dayPlan: dayPlan,
              weightKg: weightKg,
            ),
          ),
          const SizedBox(height: 12),
          // 2-column tonal quick-action tiles.
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.grid_view_rounded,
                  label: 'Pilih latihan lain',
                  onTap: onSeeAllPrograms,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.event_repeat_rounded,
                  label: planActionLabel,
                  accent: plan != null && !plan.isFinished,
                  onTap: () => openPlan(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // 2-column Bento KPI summary (Hari ini vs Minggu ini).
          Row(
            children: [
              Expanded(
                child: _KpiBentoCard(
                  label: 'Hari ini',
                  calories: today.calories,
                  detail: '${today.minutes} menit',
                  icon: Icons.bolt_rounded,
                  iconColor: p.kunyit,
                  detailIcon: Icons.schedule_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KpiBentoCard(
                  label: 'Minggu ini',
                  calories: week.calories,
                  detail: '${week.sessions} sesi',
                  icon: Icons.calendar_today_rounded,
                  iconColor: p.matrasTeks,
                  detailIcon: Icons.check_circle_outline_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Kartu aktivitas mingguan dalam WorkinCard + strip pencapaian harian.
          WorkinCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WorkinSectionHeader(
                  title: 'Aktivitas minggu ini',
                  subtitle:
                      '$activeDays dari $weeklyTarget hari target minggu ini',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color:
                          activeDays >= weeklyTarget && weeklyTarget > 0
                              ? p.kunyit.withValues(alpha: 0.16)
                              : p.permukaanTinggi,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      activeDays >= weeklyTarget && weeklyTarget > 0
                          ? 'Target tercapai'
                          : '$activeDays/$weeklyTarget hari',
                      style: textTheme.labelSmall?.copyWith(
                        color:
                            activeDays >= weeklyTarget && weeklyTarget > 0
                                ? p.tinta
                                : p.tintaPudar,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _DailyCompletionStrip(
                  days: state.thisWeekDaily,
                  todayIndex: state.now.weekday - 1,
                ),
                const SizedBox(height: 12),
                WeeklyBarChart(
                  days: state.thisWeekDaily,
                  todayIndex: state.now.weekday - 1,
                  height: 76,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard({
    required BuildContext context,
    required AppState state,
    required PlanStatus? plan,
    required ScheduledDay? dayPlan,
    required double weightKg,
  }) {
    if (dayPlan == null || plan == null) {
      final program = state.todaysProgram;
      final label =
          state.workedOutToday ? 'Sudah latihan hari ini' : 'Latihan hari ini';
      return _TodayBlock(
        key: ValueKey('rotation-${program.id}-${state.workedOutToday}'),
        program: program,
        label: label,
        weightKg: weightKg,
        buttonLabel: state.workedOutToday ? 'Latihan lagi' : 'Mulai latihan',
      );
    }

    switch (dayPlan.status) {
      case DayPlanStatus.workout:
        final program = dayPlan.program ?? state.todaysProgram;
        final sessionPart =
            dayPlan.sessionIndex != null
                ? ' · sesi ${dayPlan.sessionIndex! + 1}/${dayPlan.totalSessionsInWeek}'
                : '';
        return _TodayBlock(
          key: ValueKey('workout-${program.id}'),
          program: program,
          label:
              'Minggu ${dayPlan.weekNumber} dari 4$sessionPart · '
              '${plan.plan.splitStyle.label}',
          weightKg: weightKg,
          buttonLabel: 'Mulai latihan',
        );

      case DayPlanStatus.missedCatchUp:
        final missedProgram = dayPlan.missedProgram!;
        return _MissedCatchUpHeroCard(
          key: ValueKey(
            'catchup-${missedProgram.id}-${dayPlan.missedDate?.toIso8601String()}',
          ),
          weekNumber: dayPlan.weekNumber,
          missedDate: dayPlan.missedDate!,
          program: missedProgram,
          mobilityProgram: dayPlan.mobilityProgram,
          weightKg: weightKg,
          onStart: () => startWorkout(context, missedProgram),
          onSkip:
              () => AppScope.read(
                context,
              ).skipMissedPlanDay(dayPlan.missedDate!),
          onStartMobility:
              dayPlan.mobilityProgram == null
                  ? null
                  : () => startWorkout(context, dayPlan.mobilityProgram!),
        );

      case DayPlanStatus.restMobility:
        return _RestDayHeroCard(
          key: ValueKey('rest-${dayPlan.mobilityProgram?.id ?? 'none'}'),
          weekNumber: dayPlan.weekNumber,
          mobilityProgram: dayPlan.mobilityProgram,
          weightKg: weightKg,
          onStartMobility:
              dayPlan.mobilityProgram == null
                  ? null
                  : () => startWorkout(context, dayPlan.mobilityProgram!),
          onOpenPlan: () => openPlan(context),
        );

      case DayPlanStatus.completed:
        final program = dayPlan.program ?? state.todaysProgram;
        return _TodayBlock(
          key: ValueKey('done-${program.id}'),
          program: program,
          label: 'Sesi hari ini selesai · Minggu ${dayPlan.weekNumber} dari 4',
          weightKg: weightKg,
          buttonLabel: 'Latihan lagi',
        );
    }
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({
    required this.streakDays,
    required this.activeToday,
  });

  final int streakDays;
  final bool activeToday;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasStreak = streakDays > 0;
    final bg =
        hasStreak ? p.kunyit.withValues(alpha: 0.16) : p.permukaan;
    final border =
        hasStreak
            ? p.kunyit.withValues(alpha: 0.42)
            : p.garis.withValues(alpha: 0.9);

    return Tooltip(
      message: 'Streak $streakDays hari',
      child: Semantics(
        label: 'Streak $streakDays hari',
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 18,
                color: hasStreak ? p.kunyit : p.tintaPudar,
              ),
              const SizedBox(width: 4),
              Text(
                '$streakDays',
                style: numeralStyle(
                  20,
                  color: hasStreak ? p.tinta : p.tintaPudar,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroDetailAffordance extends StatelessWidget {
  const _HeroDetailAffordance({
    required this.foreground,
    required this.background,
    this.borderColor,
  });

  final Color foreground;
  final Color background;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Detail',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(width: 3),
          Icon(Icons.arrow_forward_rounded, size: 13, color: foreground),
        ],
      ),
    );
  }
}

class _HeroFigureStage extends StatelessWidget {
  const _HeroFigureStage({
    required this.exerciseId,
    required this.figureColor,
    required this.background,
    required this.borderColor,
  });

  final String exerciseId;
  final Color figureColor;
  final Color background;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 82,
        height: 86,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: borderColor),
        ),
        child: ExerciseFigure(
          exerciseId: exerciseId,
          color: figureColor,
          animate: false,
        ),
      ),
    );
  }
}

class _TodayBlock extends StatelessWidget {
  const _TodayBlock({
    super.key,
    required this.program,
    required this.label,
    required this.weightKg,
    required this.buttonLabel,
  });

  final WorkoutProgram program;
  final String label;
  final double weightKg;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final onBlock = p.onMatras;
    final onBlockSoft = p.onMatras.withValues(alpha: 0.82);
    final figureId = _primaryExerciseId(program);
    final radius = BorderRadius.circular(AppRadius.lg);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.matras, p.matrasDeep],
        ),
        borderRadius: radius,
        boxShadow:
            isLight
                ? [
                  BoxShadow(
                    color: p.matrasDeep.withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ]
                : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProgramDetailScreen(program: program),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WorkinCategoryPill.focus(
                            program.focus,
                            palette: p,
                            compact: true,
                            onDark: true,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            label,
                            style: textTheme.bodySmall?.copyWith(
                              color: onBlockSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            program.name,
                            style: textTheme.titleLarge?.copyWith(
                              color: onBlock,
                              fontSize: 24,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            program.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: onBlockSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _HeroDetailAffordance(
                          foreground: onBlock,
                          background: Colors.white.withValues(alpha: 0.14),
                          borderColor: Colors.white.withValues(alpha: 0.18),
                        ),
                        if (figureId != null) ...[
                          const SizedBox(height: 10),
                          _HeroFigureStage(
                            exerciseId: figureId,
                            figureColor: onBlock.withValues(alpha: 0.92),
                            background: Colors.white.withValues(alpha: 0.10),
                            borderColor: Colors.white.withValues(alpha: 0.14),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(height: 1, color: onBlock.withValues(alpha: 0.14)),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Metric(
                        value: '${program.totalMinutes}',
                        label: 'menit',
                        color: onBlock,
                        labelColor: onBlockSoft,
                      ),
                    ),
                    Expanded(
                      child: Metric(
                        value: formatNumber(program.estimateCalories(weightKg)),
                        label: 'kkal perkiraan',
                        color: onBlock,
                        labelColor: onBlockSoft,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LevelBars(
                            level: program.level,
                            color: p.kunyit,
                            emptyColor: onBlock.withValues(alpha: 0.25),
                            height: 24,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            program.level.label,
                            style: textTheme.bodySmall?.copyWith(
                              color: onBlockSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.kunyit,
                    foregroundColor: p.onKunyit,
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    startWorkout(context, program);
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(buttonLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RestDayHeroCard extends StatelessWidget {
  const _RestDayHeroCard({
    super.key,
    required this.weekNumber,
    required this.mobilityProgram,
    required this.weightKg,
    required this.onStartMobility,
    required this.onOpenPlan,
  });

  final int weekNumber;
  final WorkoutProgram? mobilityProgram;
  final double weightKg;
  final VoidCallback? onStartMobility;
  final VoidCallback onOpenPlan;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final program = mobilityProgram;
    final airDeep = Color.lerp(p.air, const Color(0xFF0E2934), 0.36)!;
    final onCard = p.onAir;
    final onCardSoft = p.onAir.withValues(alpha: 0.84);
    final figureId = program == null ? null : _primaryExerciseId(program);
    final radius = BorderRadius.circular(AppRadius.lg);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.air, airDeep],
        ),
        borderRadius: radius,
        boxShadow:
            isLight
                ? [
                  BoxShadow(
                    color: airDeep.withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ]
                : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap:
              program == null
                  ? null
                  : () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProgramDetailScreen(program: program),
                      ),
                    );
                  },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.20),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.self_improvement_rounded,
                                  size: 14,
                                  color: onCard,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Hari istirahat — Pemulihan aktif',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: onCard,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (program != null) ...[
                            Text(
                              program.name,
                              style: textTheme.titleLarge?.copyWith(
                                color: onCard,
                                fontSize: 23,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Opsional di hari istirahat minggu $weekNumber. '
                              'Bantu sendi lebih rileks, atau lewati jika tubuh '
                              'butuh istirahat penuh.',
                              style: textTheme.bodySmall?.copyWith(
                                color: onCardSoft,
                              ),
                            ),
                          ] else ...[
                            Text(
                              'Istirahat penuh hari ini',
                              style: textTheme.titleLarge?.copyWith(
                                color: onCard,
                                fontSize: 23,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Otot berkembang saat pemulihan. Sesi minggu '
                              '$weekNumber berikutnya akan muncul sesuai '
                              'jadwalmu.',
                              style: textTheme.bodySmall?.copyWith(
                                color: onCardSoft,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (program != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _HeroDetailAffordance(
                            foreground: onCard,
                            background: Colors.white.withValues(alpha: 0.16),
                            borderColor: Colors.white.withValues(alpha: 0.20),
                          ),
                          if (figureId != null) ...[
                            const SizedBox(height: 10),
                            _HeroFigureStage(
                              exerciseId: figureId,
                              figureColor: onCard.withValues(alpha: 0.92),
                              background: Colors.white.withValues(alpha: 0.12),
                              borderColor: Colors.white.withValues(alpha: 0.18),
                            ),
                          ],
                        ],
                      )
                    else
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Icon(
                          Icons.spa_rounded,
                          size: 28,
                          color: onCard,
                        ),
                      ),
                  ],
                ),
                if (program != null) ...[
                  const SizedBox(height: 16),
                  Container(height: 1, color: onCard.withValues(alpha: 0.16)),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Metric(
                          value: '${program.totalMinutes}',
                          label: 'menit',
                          color: onCard,
                          labelColor: onCardSoft,
                        ),
                      ),
                      Expanded(
                        child: Metric(
                          value: formatNumber(
                            program.estimateCalories(weightKg),
                          ),
                          label: 'kkal perkiraan',
                          color: onCard,
                          labelColor: onCardSoft,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              program.focus.label,
                              style: textTheme.titleMedium?.copyWith(
                                color: onCard,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Opsional',
                              style: textTheme.bodySmall?.copyWith(
                                color: onCardSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: onCard,
                      foregroundColor: airDeep,
                    ),
                    onPressed:
                        onStartMobility == null
                            ? null
                            : () {
                              HapticFeedback.lightImpact();
                              onStartMobility!();
                            },
                    icon: const Icon(Icons.self_improvement_rounded),
                    label: const Text('Mulai mobilitas'),
                  ),
                ] else ...[
                  const SizedBox(height: 18),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: onCard,
                      side: BorderSide(
                        color: onCard.withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                    ),
                    onPressed: onOpenPlan,
                    child: const Text('Lihat jadwal 4 minggu'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissedCatchUpHeroCard extends StatelessWidget {
  const _MissedCatchUpHeroCard({
    super.key,
    required this.weekNumber,
    required this.missedDate,
    required this.program,
    required this.mobilityProgram,
    required this.weightKg,
    required this.onStart,
    required this.onSkip,
    required this.onStartMobility,
  });

  final int weekNumber;
  final DateTime missedDate;
  final WorkoutProgram program;
  final WorkoutProgram? mobilityProgram;
  final double weightKg;
  final VoidCallback onStart;
  final VoidCallback onSkip;
  final VoidCallback? onStartMobility;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final figureId = _primaryExerciseId(program);
    final radius = BorderRadius.circular(AppRadius.lg);
    final bgTop = Color.alphaBlend(
      p.kunyit.withValues(alpha: isLight ? 0.14 : 0.18),
      p.permukaan,
    );
    final bgBottom = Color.alphaBlend(
      p.kunyit.withValues(alpha: isLight ? 0.05 : 0.08),
      p.permukaan,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgTop, bgBottom],
        ),
        borderRadius: radius,
        border: Border.all(color: p.kunyit.withValues(alpha: 0.46), width: 1.2),
        boxShadow:
            isLight
                ? const [
                  BoxShadow(
                    color: Color(0x0D111C17),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ]
                : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProgramDetailScreen(program: program),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.kunyit.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 14,
                                  color: p.tinta,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    'Sesi terlewat · Minggu $weekNumber dari 4',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: p.tinta,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            program.name,
                            style: textTheme.titleLarge?.copyWith(
                              fontSize: 23,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Jadwal ${formatDayDate(missedDate)} belum '
                            'dikerjakan. Kerjakan hari ini atau lewati tanpa '
                            'menggeser jadwal.',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _HeroDetailAffordance(
                          foreground: p.tinta,
                          background: p.permukaan.withValues(alpha: 0.75),
                          borderColor: p.garis,
                        ),
                        if (figureId != null) ...[
                          const SizedBox(height: 10),
                          _HeroFigureStage(
                            exerciseId: figureId,
                            figureColor: p.tinta,
                            background: p.permukaan.withValues(alpha: 0.72),
                            borderColor: p.kunyit.withValues(alpha: 0.30),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(height: 1, color: p.garis.withValues(alpha: 0.85)),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Metric(
                        value: '${program.totalMinutes}',
                        label: 'menit',
                      ),
                    ),
                    Expanded(
                      child: Metric(
                        value: formatNumber(program.estimateCalories(weightKg)),
                        label: 'kkal perkiraan',
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            program.focus.label,
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(program.level.label, style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    onStart();
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Kerjakan sekarang'),
                ),
                const SizedBox(height: 6),
                // Satu baris aksi ringan (tanpa menumpuk 3 tombol full-width).
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: p.tintaPudar,
                          minimumSize: const Size(48, 44),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          onSkip();
                        },
                        child: const Text('Lewati sesi'),
                      ),
                    ),
                    if (mobilityProgram != null && onStartMobility != null) ...[
                      Container(width: 1, height: 18, color: p.garis),
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: p.air,
                            minimumSize: const Size(48, 44),
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            onStartMobility!();
                          },
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Mobilitas (${mobilityProgram!.totalMinutes} mnt)',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissedCatchUpBanner extends StatelessWidget {
  const _MissedCatchUpBanner({
    required this.missedDate,
    required this.program,
    required this.onStart,
    required this.onSkip,
  });

  final DateTime missedDate;
  final WorkoutProgram program;
  final VoidCallback onStart;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final bg = Color.alphaBlend(
      p.kunyit.withValues(alpha: isLight ? 0.10 : 0.14),
      p.permukaan,
    );

    return WorkinCard(
      color: bg,
      borderColor: p.kunyit.withValues(alpha: 0.42),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: p.kunyit.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.history_rounded, size: 16, color: p.tinta),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sesi ${formatDayDate(missedDate)} terlewat',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${program.name} · ${program.totalMinutes} mnt',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: p.permukaan.withValues(alpha: 0.7),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onStart();
                  },
                  child: const Text('Kerjakan sekarang'),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  foregroundColor: p.tintaPudar,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onSkip();
                },
                child: const Text('Lewati sesi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;

    return WorkinCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      color:
          accent
              ? Color.alphaBlend(
                p.matras.withValues(alpha: isLight ? 0.06 : 0.16),
                p.permukaan,
              )
              : p.permukaan,
      borderColor: accent ? p.matras.withValues(alpha: 0.30) : null,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color:
                    accent
                        ? p.matras.withValues(alpha: isLight ? 0.14 : 0.28)
                        : p.permukaanTinggi,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, size: 18, color: p.matrasTeks),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: p.tinta,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: p.tintaPudar,
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiBentoCard extends StatelessWidget {
  const _KpiBentoCard({
    required this.label,
    required this.calories,
    required this.detail,
    required this.icon,
    required this.iconColor,
    required this.detailIcon,
  });

  final String label;
  final double calories;
  final String detail;
  final IconData icon;
  final Color iconColor;
  final IconData detailIcon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return WorkinCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: p.tintaPudar,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              text: formatNumber(calories),
              style: numeralStyle(34, color: p.tinta),
              children: [
                TextSpan(
                  text: ' kkal',
                  style: numeralStyle(
                    15,
                    color: p.tintaPudar,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(detailIcon, size: 13, color: p.tintaPudar),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: p.tintaPudar,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyCompletionStrip extends StatelessWidget {
  const _DailyCompletionStrip({
    required this.days,
    required this.todayIndex,
  });

  final List<ActivityTotal> days;
  final int todayIndex;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: Center(
                child: _CompletionDot(
                  done: days[i].sessions > 0,
                  isToday: i == todayIndex,
                  palette: p,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CompletionDot extends StatelessWidget {
  const _CompletionDot({
    required this.done,
    required this.isToday,
    required this.palette,
  });

  final bool done;
  final bool isToday;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    if (done) {
      return Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: isToday ? palette.kunyit : palette.matras,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.check_rounded,
          size: 13,
          color: isToday ? palette.onKunyit : palette.onMatras,
        ),
      );
    }

    if (isToday) {
      return Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: palette.kunyit, width: 1.8),
        ),
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: palette.kunyit,
            shape: BoxShape.circle,
          ),
        ),
      );
    }

    return SizedBox(
      width: 20,
      height: 20,
      child: Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: palette.garis,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
