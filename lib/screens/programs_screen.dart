import 'package:flutter/material.dart';

import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/level_bars.dart';
import '../widgets/segment_label.dart';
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
    ].where((g) => g.$2.isNotEmpty);

    return Scaffold(
      appBar: AppBar(title: const Text('Latihan')),
      body: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 32),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: _PlanCard(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 12, 4),
            child: Row(
              children: [
                Expanded(child: Text('Latihanku', style: textTheme.titleLarge)),
                TextButton.icon(
                  onPressed: () => openCustomWorkoutEditor(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Buat latihan'),
                ),
              ],
            ),
          ),
          if (custom.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                'Susun latihan sendiri dari gerakan di pustaka: atur '
                'repetisi, putaran, dan istirahatnya.',
                style: textTheme.bodySmall,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _ProgramGroupCard(
                programs: [for (final c in custom) programFromCustom(c)],
                weightKg: weight,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Text('Pustaka', style: textTheme.titleLarge),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Semua',
                  selected: _focus == null,
                  onTap: () => setState(() => _focus = null),
                ),
                for (final focus in BodyFocus.values) ...[
                  const SizedBox(width: 8),
                  _FilterChip(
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
            child: SegmentedButton<Level?>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(value: null, label: SegmentLabel('Semua')),
                for (final level in Level.values)
                  ButtonSegment(value: level, label: SegmentLabel(level.label)),
              ],
              selected: {_level},
              onSelectionChanged: (s) => setState(() => _level = s.first),
            ),
          ),
          if (programs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: Text(
                'Belum ada program untuk pilihan ini. Coba ganti kategori '
                'atau level lain.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
              ),
            ),
          for (final (focus, list) in groups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: p.focusColor(focus),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(focus.label, style: textTheme.titleMedium),
                  ),
                  Text('${list.length} program', style: textTheme.bodySmall),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _ProgramGroupCard(programs: list, weightKg: weight),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => onTap(),
    );
  }
}

class _ProgramGroupCard extends StatelessWidget {
  const _ProgramGroupCard({required this.programs, required this.weightKg});

  final List<WorkoutProgram> programs;
  final double weightKg;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.garis),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < programs.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _ProgramRow(program: programs[i], weightKg: weightKg),
          ],
        ],
      ),
    );
  }
}

class _ProgramRow extends StatelessWidget {
  const _ProgramRow({required this.program, required this.weightKg});

  final WorkoutProgram program;
  final double weightKg;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final focusColor = p.focusColor(program.focus);

    return InkWell(
      onTap:
          () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProgramDetailScreen(program: program),
            ),
          ),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                      Text(program.name, style: textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(program.description, style: textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: '${program.totalMinutes}',
                        style: numeralStyle(26),
                        children: [
                          TextSpan(
                            text: ' mnt',
                            style: numeralStyle(
                              14,
                              color: p.tintaPudar,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '±${formatNumber(program.estimateCalories(weightKg))} kkal',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _CategoryBadge(
                  label: program.focus.label,
                  dotColor: focusColor,
                ),
                if (!program.isCustom)
                  LevelBars(
                    level: program.level,
                    showLabel: true,
                    labelColor: p.tinta,
                  )
                else
                  Text('Buatan sendiri', style: textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  size: 14,
                  color: p.matrasTeks,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    program.source.origin,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(color: p.matrasTeks),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label, required this.dotColor});

  final String label;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.latar,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.garis),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: p.tinta),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pintu masuk program 4 minggu, dengan status split & progres jika aktif.
class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    final status = AppScope.of(context).planStatus;
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final String subtitle;
    if (status == null) {
      subtitle = 'Atur gaya split dan hari latihan Sen–Min selama 4 minggu';
    } else if (status.isFinished) {
      subtitle =
          '${status.plan.splitStyle.label} · Selesai '
          '(${status.doneCount} dari ${status.totalCount} sesi)';
    } else {
      subtitle =
          '${status.plan.splitStyle.label} · Minggu ${status.currentWeek} dari 4 '
          '· ${status.doneCount}/${status.totalCount} sesi';
    }

    return Material(
      color: p.matras,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openPlan(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Program 4 minggu',
                      style: textTheme.titleLarge?.copyWith(color: p.onMatras),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: p.onMatras.withValues(alpha: 0.8),
                      ),
                    ),
                    if (status != null) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value:
                              status.totalCount == 0
                                  ? 0
                                  : status.doneCount / status.totalCount,
                          minHeight: 4,
                          color: p.kunyit,
                          backgroundColor: p.onMatras.withValues(alpha: 0.2),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: p.onMatras),
            ],
          ),
        ),
      ),
    );
  }
}
