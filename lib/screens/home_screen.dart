import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../services/plan_builder.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/level_advice_card.dart';
import '../widgets/level_bars.dart';
import '../widgets/metric.dart';
import '../widgets/weekly_bar_chart.dart';
import 'plan_screen.dart';
import 'program_detail_screen.dart';
import 'workout_player_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSeeAllPrograms});

  final VoidCallback onSeeAllPrograms;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final today = state.today;
    final week = state.thisWeek;
    final advice = state.levelAdvice;
    final plan = state.planStatus;
    final dayPlan = state.todayDayPlan;
    final weightKg = state.weightKg ?? 60;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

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

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text(formatDayDate(state.now), style: textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(heading, style: textTheme.headlineMedium),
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
            const SizedBox(height: 16),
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
          const SizedBox(height: 4),
          Wrap(
            spacing: 16,
            children: [
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: onSeeAllPrograms,
                child: const Text('Pilih latihan lain'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => openPlan(context),
                child: Text(
                  plan == null
                      ? 'Ikuti program 4 minggu'
                      : plan.isFinished
                      ? 'Program 4 minggu selesai'
                      : 'Jadwal 4 minggu',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            label: 'Hari ini',
            calories: today.calories,
            detail: '${today.minutes} menit',
          ),
          const Divider(),
          _SummaryRow(
            label: 'Minggu ini',
            calories: week.calories,
            detail: '${week.sessions} sesi',
          ),
          const SizedBox(height: 24),
          Text(
            '${state.activeDaysThisWeek} dari ${state.weeklyTargetDays} hari target minggu ini',
            style: textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          WeeklyBarChart(
            days: state.thisWeekDaily,
            todayIndex: state.now.weekday - 1,
            height: 72,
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
    final onBlock = p.onMatras;
    final onBlockSoft = p.onMatras.withValues(alpha: 0.8);

    return Material(
      color: p.matras,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap:
            () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProgramDetailScreen(program: program),
              ),
            ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: textTheme.bodyMedium?.copyWith(color: onBlockSoft),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: onBlock.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: p.kunyit,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      program.focus.label,
                      style: textTheme.labelSmall?.copyWith(color: onBlock),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                program.name,
                style: textTheme.titleLarge?.copyWith(
                  color: onBlock,
                  fontSize: 24,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                program.description,
                style: textTheme.bodySmall?.copyWith(color: onBlockSoft),
              ),
              const SizedBox(height: 16),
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
                          height: 26,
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
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.kunyit,
                  foregroundColor: p.onKunyit,
                ),
                onPressed: () => startWorkout(context, program),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(buttonLabel),
              ),
            ],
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
    final program = mobilityProgram;

    return Material(
      color: p.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.garis),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap:
            program == null
                ? null
                : () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProgramDetailScreen(program: program),
                  ),
                ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: p.focusColor(BodyFocus.mobility),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Hari istirahat — Pemulihan aktif',
                      style: textTheme.titleSmall?.copyWith(
                        color: p.focusColor(BodyFocus.mobility),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (program != null) ...[
                Text(
                  program.name,
                  style: textTheme.titleLarge?.copyWith(fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  'Opsional di hari istirahat minggu $weekNumber. '
                  'Bantu sendi lebih rileks, atau lewati saja jika tubuh butuh '
                  'istirahat penuh.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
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
                          Text('Opsional', style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onStartMobility,
                  icon: const Icon(Icons.self_improvement_outlined),
                  label: const Text('Mulai mobilitas'),
                ),
              ] else ...[
                Text(
                  'Istirahat penuh hari ini',
                  style: textTheme.titleLarge?.copyWith(fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  'Otot berkembang saat pemulihan. Sesi minggu $weekNumber '
                  'berikutnya akan muncul sesuai jadwalmu.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: onOpenPlan,
                  child: const Text('Lihat jadwal 4 minggu'),
                ),
              ],
            ],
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

    return Material(
      color: p.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.garis),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: p.kunyit,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sesi terlewat · Minggu $weekNumber dari 4',
                    style: textTheme.titleSmall?.copyWith(color: p.tinta),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              program.name,
              style: textTheme.titleLarge?.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 4),
            Text(
              'Jadwal ${formatDayDate(missedDate)} belum dikerjakan. '
              'Kamu bisa kerjakan hari ini atau lewati tanpa menggeser jadwal '
              'minggu berjalan.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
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
                      Text(program.focus.label, style: textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(program.level.label, style: textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Kerjakan sekarang'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onSkip,
              child: const Text('Lewati sesi'),
            ),
            if (mobilityProgram != null && onStartMobility != null) ...[
              const SizedBox(height: 4),
              Center(
                child: TextButton(
                  onPressed: onStartMobility,
                  child: Text(
                    'Atau mulai mobilitas (${mobilityProgram!.totalMinutes} mnt)',
                  ),
                ),
              ),
            ],
          ],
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.permukaan,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: p.kunyit,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sesi ${formatDayDate(missedDate)} terlewat',
                  style: textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${program.name} (${program.totalMinutes} mnt). Kerjakan kapan '
            'sempat atau lewati tanpa menggeser jadwal minggu ini.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: onStart,
                  child: const Text('Kerjakan sekarang'),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onSkip,
                child: const Text('Lewati sesi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.calories,
    required this.detail,
  });

  final String label;
  final double calories;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.titleMedium),
                Text(detail, style: textTheme.bodySmall),
              ],
            ),
          ),
          Text.rich(
            TextSpan(
              text: formatNumber(calories),
              style: numeralStyle(32),
              children: [
                TextSpan(
                  text: ' kkal',
                  style: numeralStyle(
                    16,
                    color: context.palette.tintaPudar,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
