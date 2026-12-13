import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/workout_library.dart';
import '../models/custom_workout.dart';
import '../models/exercise.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/exercise_figure.dart';
import '../widgets/level_bars.dart';
import '../widgets/workin_ui.dart';
import 'custom_workout_screen.dart';
import 'workout_player_screen.dart';

class ProgramDetailScreen extends StatelessWidget {
  const ProgramDetailScreen({super.key, required this.program});

  final WorkoutProgram program;

  Future<void> _confirmDelete(BuildContext context, CustomWorkout w) async {
    final delete = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Hapus ${w.name}?'),
            content: const Text(
              'Riwayat latihan yang sudah tercatat tetap ada.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: context.palette.bahaya,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
    );
    if (delete != true || !context.mounted) return;
    Navigator.of(context).pop();
    await AppScope.read(context).deleteCustomWorkout(w.id);
  }

  void _openExercisePreview(
    BuildContext context,
    WorkoutStep step,
    Color accentColor,
  ) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder:
          (_) => _ExercisePreviewSheet(
            step: step,
            accentColor: accentColor,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final weight = state.weightKg ?? 60;
    final p = context.palette;

    // Latihan buatan diambil ulang dari state supaya hasil edit langsung
    // terlihat.
    final custom =
        this.program.isCustom
            ? state.customWorkoutById(
              this.program.id.substring(CustomWorkout.programPrefix.length),
            )
            : null;
    final program = custom == null ? this.program : programFromCustom(custom);
    final focusColor = p.focusColor(program.focus);
    final caloriesText = formatNumber(program.estimateCalories(weight));

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (custom != null) ...[
            IconButton(
              tooltip: 'Ubah latihan',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => openCustomWorkoutEditor(context, custom),
            ),
            IconButton(
              tooltip: 'Hapus latihan',
              icon: Icon(Icons.delete_outline, color: p.bahaya),
              onPressed: () => _confirmDelete(context, custom),
            ),
            const SizedBox(width: 4),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ProgramHero(
              program: program,
              weightKg: weight,
              focusColor: focusColor,
            ),
            if (program.warmUp.isNotEmpty) ...[
              const SizedBox(height: 24),
              WorkinSectionHeader(
                title: 'Pemanasan',
                subtitle: '${program.warmUp.length} gerakan pengantar',
              ),
              const SizedBox(height: 10),
              _PhaseStepCard(
                steps: program.warmUp,
                accentColor: p.matrasTeks,
                numbered: false,
                onStepTap:
                    (step) => _openExercisePreview(context, step, p.matrasTeks),
              ),
            ],
            const SizedBox(height: 24),
            WorkinSectionHeader(
              title:
                  program.rounds > 1
                      ? 'Gerakan inti, ${program.rounds} putaran'
                      : 'Gerakan inti',
              subtitle:
                  program.restSeconds > 0
                      ? 'Istirahat ${program.restSeconds} detik di antara gerakan'
                      : 'Tanpa jeda, langsung lanjut ke gerakan berikutnya',
            ),
            const SizedBox(height: 10),
            _PhaseStepCard(
              steps: program.steps,
              accentColor: focusColor,
              numbered: true,
              onStepTap: (step) => _openExercisePreview(context, step, focusColor),
            ),
            if (program.coolDown.isNotEmpty) ...[
              const SizedBox(height: 24),
              WorkinSectionHeader(
                title: 'Pendinginan',
                subtitle: '${program.coolDown.length} gerakan peregangan',
              ),
              const SizedBox(height: 10),
              _PhaseStepCard(
                steps: program.coolDown,
                accentColor: p.air,
                numbered: false,
                onStepTap: (step) => _openExercisePreview(context, step, p.air),
              ),
            ],
            const SizedBox(height: 24),
            _SourceAccordion(
              source: program.source,
              title:
                  program.isCustom ? 'Panduan menyusun latihan' : 'Dasar ilmiah',
            ),
          ],
        ),
      ),
      bottomNavigationBar: WorkinActionBar(
        summaryText: '${program.totalMinutes} mnt · ±$caloriesText kkal',
        child: FilledButton.icon(
          onPressed: () {
            HapticFeedback.lightImpact();
            startWorkout(context, program);
          },
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Mulai latihan'),
        ),
      ),
    );
  }
}

/// Hero header atletis dengan tint warna kategori & 3 sel KPI bersih.
class _ProgramHero extends StatelessWidget {
  const _ProgramHero({
    required this.program,
    required this.weightKg,
    required this.focusColor,
  });

  final WorkoutProgram program;
  final double weightKg;
  final Color focusColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final perRound = program.steps.where((s) => s.kind == StepKind.main).length;

    return WorkinCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(20),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          focusColor.withValues(alpha: isLight ? 0.13 : 0.22),
          p.permukaan,
        ],
      ),
      borderColor: focusColor.withValues(alpha: isLight ? 0.26 : 0.34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (program.isCustom)
                WorkinCategoryPill(
                  label: 'Latihan buatanmu',
                  color: p.matrasTeks,
                )
              else
                WorkinCategoryPill.focus(program.focus, palette: p),
              if (!program.isCustom)
                LevelBars(
                  level: program.level,
                  height: 14,
                  showLabel: true,
                  labelColor: p.tinta,
                ),
              if (program.format != WorkoutFormat.standard)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.permukaanTinggi,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    program.format.label,
                    style: textTheme.labelSmall?.copyWith(color: p.tinta),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(program.name, style: textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(
            program.description,
            style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _KpiCell(
                  value: '${program.totalMinutes}',
                  unit: 'mnt',
                  label: 'Durasi',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiCell(
                  value: '±${formatNumber(program.estimateCalories(weightKg))}',
                  unit: 'kkal',
                  label: 'Kalori',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiCell(
                  value: '${program.rounds}×$perRound',
                  unit: '',
                  label: 'Putaran × gerak',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiCell extends StatelessWidget {
  const _KpiCell({
    required this.value,
    required this.unit,
    required this.label,
  });

  final String value;
  final String unit;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: p.permukaan,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.garis.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                text: value,
                style: numeralStyle(24, color: p.tinta),
                children: [
                  if (unit.isNotEmpty)
                    TextSpan(
                      text: ' $unit',
                      style: textTheme.labelSmall?.copyWith(
                        color: p.tintaPudar,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _PhaseStepCard extends StatelessWidget {
  const _PhaseStepCard({
    required this.steps,
    required this.accentColor,
    required this.numbered,
    required this.onStepTap,
  });

  final List<WorkoutStep> steps;
  final Color accentColor;
  final bool numbered;
  final ValueChanged<WorkoutStep> onStepTap;

  @override
  Widget build(BuildContext context) {
    return WorkinCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, indent: 16, endIndent: 16),
            _StepRow(
              step: steps[i],
              number: numbered ? i + 1 : null,
              accentColor: accentColor,
              onTap: () => onStepTap(steps[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.step,
    required this.accentColor,
    required this.onTap,
    this.number,
  });

  final WorkoutStep step;
  final Color accentColor;
  final VoidCallback onTap;

  /// Urutan gerakan inti; null untuk pemanasan/pendinginan.
  final int? number;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;

    final Widget leadingBadge;
    if (number != null) {
      leadingBadge = Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Text(
          '$number',
          style: numeralStyle(15, color: accentColor),
        ),
      );
    } else {
      final isWarmUp = step.kind == StepKind.warmUp;
      leadingBadge = Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Icon(
          isWarmUp ? Icons.whatshot_rounded : Icons.self_improvement_rounded,
          size: 16,
          color: accentColor,
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            leadingBadge,
            const SizedBox(width: 10),
            if (ExerciseFigure.hasPose(step.exercise.id))
              Container(
                width: 56,
                height: 46,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.permukaanTinggi.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ExerciseFigure(
                  exerciseId: step.exercise.id,
                  animate: false,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.exercise.name,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    step.kind == StepKind.recovery
                        ? 'Pemulihan aktif. ${step.exercise.cue}'
                        : step.exercise.cue,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(step.target, style: numeralStyle(22)),
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: p.tintaPudar.withValues(alpha: 0.65),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal bottom sheet preview gerakan interaktif dengan animasi & variasi.
class _ExercisePreviewSheet extends StatefulWidget {
  const _ExercisePreviewSheet({
    required this.step,
    required this.accentColor,
  });

  final WorkoutStep step;
  final Color accentColor;

  @override
  State<_ExercisePreviewSheet> createState() => _ExercisePreviewSheetState();
}

class _ExercisePreviewSheetState extends State<_ExercisePreviewSheet> {
  late Exercise _exercise;

  @override
  void initState() {
    super.initState();
    _exercise = widget.step.exercise;
  }

  bool get _isOriginal => _exercise.id == widget.step.exercise.id;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final easier =
        _exercise.easierId == null ? null : exerciseById(_exercise.easierId!);
    final harder =
        _exercise.harderId == null ? null : exerciseById(_exercise.harderId!);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_isOriginal)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _exercise = widget.step.exercise);
                  },
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: Text('Kembali ke ${widget.step.exercise.name}'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
            if (ExerciseFigure.hasPose(_exercise.id)) ...[
              Container(
                height: 196,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: widget.accentColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: widget.accentColor.withValues(alpha: 0.20),
                  ),
                ),
                child: ExerciseFigure(
                  exerciseId: _exercise.id,
                  animate: true,
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_exercise.name, style: textTheme.titleLarge),
                      if (_isOriginal &&
                          (widget.step.perSide ||
                              widget.step.kind == StepKind.recovery)) ...[
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (widget.step.kind == StepKind.recovery)
                              'Pemulihan aktif',
                            if (widget.step.perSide) 'Kiri & kanan bergantian',
                          ].join(' · '),
                          style: textTheme.bodySmall?.copyWith(
                            color: p.matrasTeks,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_isOriginal) ...[
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: p.permukaanTinggi,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      widget.step.target,
                      style: numeralStyle(20, color: p.tinta),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            WorkinCard(
              padding: const EdgeInsets.all(14),
              showShadow: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CARA MELAKUKAN',
                    style: kickerStyle(context, color: p.matrasTeks),
                  ),
                  const SizedBox(height: 6),
                  Text(_exercise.cue, style: textTheme.bodyMedium),
                ],
              ),
            ),
            if (easier != null || harder != null) ...[
              const SizedBox(height: 16),
              Text('Variasi gerakan', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              if (easier != null)
                _VariationTile(
                  label: 'Lebih ringan',
                  exercise: easier,
                  icon: Icons.south_west_rounded,
                  color: p.air,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _exercise = easier);
                  },
                ),
              if (easier != null && harder != null) const SizedBox(height: 8),
              if (harder != null)
                _VariationTile(
                  label: 'Lebih berat',
                  exercise: harder,
                  icon: Icons.north_east_rounded,
                  color: p.kunyit,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _exercise = harder);
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VariationTile extends StatelessWidget {
  const _VariationTile({
    required this.label,
    required this.exercise,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Exercise exercise;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return WorkinCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      showShadow: false,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: kickerStyle(context, color: p.tintaPudar),
                ),
                const SizedBox(height: 2),
                Text(
                  exercise.name,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 20, color: p.tintaPudar),
        ],
      ),
    );
  }
}

/// Accordion dasar ilmiah yang ringkas secara default agar halaman tetap bersih.
class _SourceAccordion extends StatefulWidget {
  const _SourceAccordion({required this.source, required this.title});

  final WorkoutSource source;
  final String title;

  @override
  State<_SourceAccordion> createState() => _SourceAccordionState();
}

class _SourceAccordionState extends State<_SourceAccordion> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return WorkinCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _expanded = !_expanded);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.matrasTeks.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.menu_book_outlined,
                      size: 18,
                      color: p.matrasTeks,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.source.origin,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: p.matrasTeks,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: p.tintaPudar,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 1, indent: 16, endIndent: 16),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.source.summary, style: textTheme.bodyMedium),
                      const SizedBox(height: 14),
                      Text('Cara pakai', style: textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(widget.source.schedule, style: textTheme.bodyMedium),
                      const SizedBox(height: 14),
                      Text('Rujukan', style: textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        widget.source.citation,
                        style: textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Kalori adalah perkiraan dari 2024 Compendium of '
                        'Physical Activities. Konsultasikan dengan dokter jika '
                        'punya kondisi jantung, sendi, atau baru pulih dari '
                        'cedera.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            crossFadeState:
                _expanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
            duration: duration,
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }
}
