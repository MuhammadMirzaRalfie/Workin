import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../services/plan_builder.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/level_bars.dart';
import 'program_detail_screen.dart';
import 'workout_player_screen.dart';

void openPlan(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const PlanScreen()));
}

const _weekdayFullNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Program bertahap 4 minggu: pengaturan split & hari latihan, lalu jadwal aktif.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  bool _editing = false;

  Future<void> _confirmStop(BuildContext context) async {
    final stop = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Hentikan program?'),
            content: const Text(
              'Jadwal 4 minggu dihapus. Riwayat latihanmu tetap tersimpan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Hentikan'),
              ),
            ],
          ),
    );
    if (stop == true && context.mounted) {
      setState(() => _editing = false);
      await AppScope.read(context).stopPlan();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final status = state.planStatus;
    final showEditor = status == null || _editing;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          showEditor && status != null ? 'Atur jadwal' : 'Program 4 minggu',
        ),
        actions: [
          if (status != null && _editing)
            TextButton(
              onPressed: () => setState(() => _editing = false),
              child: const Text('Batal'),
            )
          else if (status != null)
            TextButton(
              onPressed: () => _confirmStop(context),
              child: const Text('Hentikan'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body:
          showEditor
              ? _PlanEditor(
                initialPlan: status?.plan,
                onSaved: () => setState(() => _editing = false),
              )
              : _PlanSchedule(
                status: status,
                onEdit: () => setState(() => _editing = true),
              ),
    );
  }
}

class _PlanEditor extends StatefulWidget {
  const _PlanEditor({required this.initialPlan, required this.onSaved});

  final TrainingPlan? initialPlan;
  final VoidCallback onSaved;

  @override
  State<_PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<_PlanEditor> {
  late SplitStyle _splitStyle;
  late List<int> _trainingDays;
  late Map<int, BodyFocus> _customDayFocus;
  late bool _offerRestDayMobility;
  bool _initialized = false;
  String? _dayLimitMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final state = AppScope.of(context);
    final plan = widget.initialPlan;
    if (plan != null) {
      _splitStyle = plan.splitStyle;
      _trainingDays = List<int>.from(plan.trainingDays);
      _customDayFocus = Map<int, BodyFocus>.from(plan.customDayFocus);
      _offerRestDayMobility = plan.offerRestDayMobility;
    } else {
      _splitStyle = SplitStyle.hybrid;
      _trainingDays = List<int>.from(
        defaultTrainingDaysFor(planSessionsFor(state.weeklyTargetDays)),
      );
      _customDayFocus = {};
      _offerRestDayMobility = true;
    }
    _syncCustomFocusDefaults();
    _initialized = true;
  }

  void _syncCustomFocusDefaults() {
    final fallback = splitFor(_trainingDays.length);
    for (var i = 0; i < _trainingDays.length; i++) {
      final day = _trainingDays[i];
      _customDayFocus.putIfAbsent(day, () => fallback[i]);
    }
  }

  void _toggleDay(int weekday) {
    setState(() {
      if (_trainingDays.contains(weekday)) {
        if (_trainingDays.length <= TrainingPlan.minTrainingDays) {
          _dayLimitMessage =
              'Minimal ${TrainingPlan.minTrainingDays} hari latihan per minggu '
              'agar otot tetap terlatih.';
          return;
        }
        _trainingDays = [..._trainingDays]..remove(weekday);
        _dayLimitMessage = null;
      } else {
        if (_trainingDays.length >= TrainingPlan.maxTrainingDays) {
          _dayLimitMessage =
              'Maksimal ${TrainingPlan.maxTrainingDays} hari per minggu supaya '
              'ada minimal 1 hari istirahat.';
          return;
        }
        _trainingDays = [..._trainingDays, weekday]..sort();
        _dayLimitMessage = null;
      }
      _syncCustomFocusDefaults();
    });
  }

  Future<void> _pickFocusForDay(int weekday) async {
    final current = _customDayFocus[weekday] ?? BodyFocus.fullBody;
    final chosen = await showModalBottomSheet<BodyFocus>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final p = context.palette;
        final textTheme = Theme.of(context).textTheme;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Text(
                'Fokus hari ${_weekdayFullNames[weekday - 1]}',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final focus in BodyFocus.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  minTileHeight: 48,
                  leading: _FocusDot(color: p.focusColor(focus), size: 10),
                  title: Text(focus.label, style: textTheme.titleMedium),
                  trailing:
                      focus == current
                          ? Icon(Icons.check, color: p.matrasTeks)
                          : null,
                  onTap: () => Navigator.pop(context, focus),
                ),
            ],
          ),
        );
      },
    );
    if (chosen != null && mounted) {
      setState(() => _customDayFocus[weekday] = chosen);
    }
  }

  Future<void> _submit() async {
    final state = AppScope.read(context);
    final isEditing = widget.initialPlan != null;
    await state.startPlan(
      level: widget.initialPlan?.level ?? state.level,
      splitStyle: _splitStyle,
      trainingDays: _trainingDays,
      customDayFocus:
          _splitStyle == SplitStyle.custom
              ? {
                for (final day in _trainingDays)
                  day: _customDayFocus[day] ?? BodyFocus.fullBody,
              }
              : const {},
      offerRestDayMobility: _offerRestDayMobility,
      preserveProgress: isEditing,
    );
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final level = widget.initialPlan?.level ?? state.level;
    final isEditing = widget.initialPlan != null;

    final previewPlan = TrainingPlan(
      startedOn: DateTime(state.now.year, state.now.month, state.now.day),
      level: level,
      splitStyle: _splitStyle,
      trainingDays: _trainingDays,
      customDayFocus: _customDayFocus,
      offerRestDayMobility: _offerRestDayMobility,
    );
    final previewWeek = buildPlanWeeks(previewPlan).first;
    final previewByWeekday = <int, WorkoutProgram>{
      for (var i = 0; i < previewWeek.weekdays.length; i++)
        previewWeek.weekdays[i]: previewWeek.programs[i],
    };
    final restMobility =
        _offerRestDayMobility ? mobilityProgramFor(level) : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Text(
          isEditing ? 'Sesuaikan jadwal mingguan' : 'Susun jadwal 4 minggu',
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Pilih gaya split dan hari latihan di level '
          '${level.label.toLowerCase()}. Takaran naik bertahap setiap minggu '
          'mengikuti progresi ACSM.',
          style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
        ),

        const SizedBox(height: 24),
        Text('Gaya split', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        for (var i = 0; i < SplitStyle.values.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _SplitOptionCard(
            style: SplitStyle.values[i],
            selected: _splitStyle == SplitStyle.values[i],
            onTap: () => setState(() => _splitStyle = SplitStyle.values[i]),
          ),
        ],

        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Text('Hari latihan', style: textTheme.titleMedium)),
            Text(
              '${_trainingDays.length} hari/minggu',
              style: textTheme.labelMedium?.copyWith(color: p.matrasTeks),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var wd = DateTime.monday; wd <= DateTime.sunday; wd++) ...[
              if (wd > DateTime.monday) const SizedBox(width: 2),
              Expanded(
                child: _WeekdayButton(
                  label: dayShortNames[wd - 1],
                  fullName: _weekdayFullNames[wd - 1],
                  selected: _trainingDays.contains(wd),
                  onTap: () => _toggleDay(wd),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _dayLimitMessage ??
              'Pilih 2–6 hari per minggu agar tubuh tetap punya hari istirahat.',
          style: textTheme.bodySmall?.copyWith(
            color: _dayLimitMessage != null ? p.tinta : p.tintaPudar,
            fontWeight:
                _dayLimitMessage != null ? FontWeight.w600 : FontWeight.w400,
          ),
        ),

        if (_splitStyle == SplitStyle.custom) ...[
          const SizedBox(height: 24),
          Text('Fokus per hari', style: textTheme.titleMedium),
          const SizedBox(height: 12),
          _SurfaceCard(
            child: Column(
              children: [
                for (var i = 0; i < _trainingDays.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _CustomDayFocusRow(
                    weekday: _trainingDays[i],
                    focus:
                        _customDayFocus[_trainingDays[i]] ?? BodyFocus.fullBody,
                    onTap: () => _pickFocusForDay(_trainingDays[i]),
                  ),
                ],
              ],
            ),
          ),
        ],

        const SizedBox(height: 24),
        _SurfaceCard(
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            title: Text(
              'Tawarkan mobilitas di hari istirahat',
              style: textTheme.titleSmall,
            ),
            subtitle: Text(
              'Sesi peregangan opsional 10–15 mnt agar tubuh tetap segar.',
              style: textTheme.bodySmall,
            ),
            value: _offerRestDayMobility,
            activeTrackColor: p.matras,
            activeColor: p.onMatras,
            onChanged: (v) => setState(() => _offerRestDayMobility = v),
          ),
        ),

        const SizedBox(height: 24),
        Text('Pratinjau minggu ini', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        _SurfaceCard(
          child: Column(
            children: [
              for (var wd = DateTime.monday; wd <= DateTime.sunday; wd++) ...[
                if (wd > DateTime.monday) const Divider(height: 1),
                _PreviewDayRow(
                  dayLabel: dayShortNames[wd - 1],
                  program: previewByWeekday[wd],
                  restMobility: restMobility,
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),
        Text('Ringkasan 4 minggu', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        _SurfaceCard(
          child: Column(
            children: [
              for (var week = 1; week <= TrainingPlan.weeks; week++) ...[
                if (week > 1) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '$week',
                          style: numeralStyle(24, color: p.matrasTeks),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Minggu $week', style: textTheme.titleSmall),
                            Text(weekChange(week), style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Simpan jadwal' : 'Mulai rencana 4 minggu'),
        ),
      ],
    );
  }
}

class _SplitOptionCard extends StatelessWidget {
  const _SplitOptionCard({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final SplitStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      selected: selected,
      button: true,
      label: '${style.label}. ${style.description}',
      child: Material(
        color: p.permukaan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? p.matras : p.garis,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? p.matrasTeks : p.garis,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(style.label, style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          style.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekdayButton extends StatelessWidget {
  const _WeekdayButton({
    required this.label,
    required this.fullName,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String fullName;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: '$fullName, ${selected ? 'hari latihan' : 'hari istirahat'}',
      child: Material(
        color: selected ? p.matras : p.permukaan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: selected ? p.matras : p.garis),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: textTheme.labelMedium?.copyWith(
                  color: selected ? p.onMatras : p.tinta,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomDayFocusRow extends StatelessWidget {
  const _CustomDayFocusRow({
    required this.weekday,
    required this.focus,
    required this.onTap,
  });

  final int weekday;
  final BodyFocus focus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                child: Text(
                  _weekdayFullNames[weekday - 1],
                  style: textTheme.titleSmall,
                ),
              ),
              _FocusDot(color: p.focusColor(focus), size: 8),
              const SizedBox(width: 8),
              Expanded(child: Text(focus.label, style: textTheme.bodyMedium)),
              Icon(Icons.chevron_right, size: 20, color: p.tintaPudar),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewDayRow extends StatelessWidget {
  const _PreviewDayRow({
    required this.dayLabel,
    required this.program,
    required this.restMobility,
  });

  final String dayLabel;
  final WorkoutProgram? program;
  final WorkoutProgram? restMobility;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    final Color dotColor;
    final String title;
    final String trailing;
    if (program != null) {
      dotColor = p.focusColor(program!.focus);
      title = '${program!.focus.label} · ${program!.name}';
      trailing = '${program!.totalMinutes} mnt';
    } else if (restMobility != null) {
      dotColor = p.focusColor(BodyFocus.mobility);
      title = 'Istirahat · ${restMobility!.name}';
      trailing = '${restMobility!.totalMinutes} mnt';
    } else {
      dotColor = p.garis;
      title = 'Hari istirahat';
      trailing = 'Istirahat';
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: Text(
                dayLabel,
                style: textTheme.labelMedium?.copyWith(
                  color: program != null ? p.tinta : p.tintaPudar,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _FocusDot(color: dotColor, size: 8),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: program != null ? p.tinta : p.tintaPudar,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(trailing, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _PlanSchedule extends StatelessWidget {
  const _PlanSchedule({required this.status, required this.onEdit});

  final PlanStatus status;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final plan = status.plan;
    final nextLevel =
        plan.level == Level.lanjutan
            ? null
            : Level.values[plan.level.index + 1];
    final daysSummary = plan.trainingDays
        .map((d) => dayShortNames[d - 1])
        .join(', ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            LevelBars(level: plan.level),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${plan.level.label} · ${plan.splitStyle.label}',
                style: textTheme.titleSmall?.copyWith(color: p.matrasTeks),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          status.isFinished
              ? 'Program selesai'
              : 'Minggu ${status.currentWeek} dari ${TrainingPlan.weeks}',
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Hari latihan: $daysSummary (${plan.sessionsPerWeek} sesi/minggu)'
          '${plan.offerRestDayMobility ? ' · Mobilitas hari istirahat aktif' : ''}',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Text.rich(
          TextSpan(
            text: '${status.doneCount}',
            style: numeralStyle(40),
            children: [
              TextSpan(
                text: ' / ${status.totalCount} sesi selesai',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value:
                status.totalCount == 0
                    ? 0
                    : status.doneCount / status.totalCount,
            minHeight: 6,
          ),
        ),
        if (!status.isFinished) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('Atur jadwal'),
          ),
        ],
        if (status.isFinished) ...[
          const SizedBox(height: 20),
          Text(
            nextLevel == null
                ? 'Kamu sudah di level tertinggi. Ulangi program untuk '
                    'mempertahankan kebugaran.'
                : 'Kalau minggu terakhir terasa ringan, lanjutkan di level '
                    '${nextLevel.label.toLowerCase()}.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          if (nextLevel != null) ...[
            FilledButton(
              onPressed: () async {
                final state = AppScope.read(context);
                await state.setLevel(nextLevel);
                await state.startPlan(
                  level: nextLevel,
                  splitStyle: plan.splitStyle,
                  trainingDays: plan.trainingDays,
                  customDayFocus: plan.customDayFocus,
                  offerRestDayMobility: plan.offerRestDayMobility,
                );
              },
              child: Text('Mulai lagi di level ${nextLevel.label}'),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton(
            onPressed:
                () => AppScope.read(context).startPlan(
                  level: plan.level,
                  splitStyle: plan.splitStyle,
                  trainingDays: plan.trainingDays,
                  customDayFocus: plan.customDayFocus,
                  offerRestDayMobility: plan.offerRestDayMobility,
                ),
            child: const Text('Ulangi level ini'),
          ),
        ],
        for (final week in status.weeks) ...[
          const SizedBox(height: 24),
          Text('Minggu ${week.number}', style: textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(
            '${formatShortDate(week.start)} sampai '
            '${formatShortDate(week.end.subtract(const Duration(days: 1)))}. '
            '${weekChange(week.number)}',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          _SurfaceCard(
            child: Column(
              children: [
                for (var i = 0; i < week.programs.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _PlanRow(
                    weekday:
                        i < week.weekdays.length ? week.weekdays[i] : null,
                    program: week.programs[i],
                    done: status.done[week.number - 1][i],
                    skipped: status.skipped[week.number - 1][i],
                    isNext:
                        week.number == status.currentWeek &&
                        i == status.nextIndex,
                    missed: week.number < status.currentWeek,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.weekday,
    required this.program,
    required this.done,
    required this.skipped,
    required this.isNext,
    required this.missed,
  });

  final int? weekday;
  final WorkoutProgram program;
  final bool done;
  final bool skipped;
  final bool isNext;

  /// Minggunya sudah lewat.
  final bool missed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final faded = (missed || skipped) && !done;

    final Widget leading;
    if (done) {
      leading = Icon(Icons.check_circle, color: p.matrasTeks);
    } else if (skipped) {
      leading = Icon(Icons.remove_circle_outline, color: p.tintaPudar);
    } else if (isNext) {
      leading = Icon(Icons.radio_button_checked, color: p.kunyit);
    } else {
      leading = Icon(Icons.radio_button_unchecked, color: p.garis);
    }

    final dayPrefix =
        weekday == null ? '' : '${dayShortNames[weekday! - 1]} · ';
    final subtitle =
        skipped
            ? 'Dilewati'
            : faded
            ? 'Terlewat'
            : '${program.totalMinutes} mnt · ${program.rounds} putaran';

    return InkWell(
      onTap:
          () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProgramDetailScreen(program: program),
            ),
          ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _FocusDot(color: p.focusColor(program.focus), size: 8),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '$dayPrefix${program.focus.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    program.name,
                    style: textTheme.titleMedium?.copyWith(
                      color: faded ? p.tintaPudar : null,
                    ),
                  ),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            if (isNext)
              IconButton.filled(
                tooltip: 'Mulai ${program.name}',
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: p.kunyit,
                  foregroundColor: p.onKunyit,
                ),
                onPressed: () => startWorkout(context, program),
                icon: const Icon(Icons.play_arrow_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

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
      child: child,
    );
  }
}

class _FocusDot extends StatelessWidget {
  const _FocusDot({required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
