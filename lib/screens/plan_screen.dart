import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../services/plan_builder.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/level_bars.dart';
import '../widgets/workin_ui.dart';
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
                style: TextButton.styleFrom(
                  foregroundColor: context.palette.bahaya,
                ),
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
    final p = context.palette;

    final appBar = AppBar(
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
            style: TextButton.styleFrom(foregroundColor: p.bahaya),
            onPressed: () => _confirmStop(context),
            child: const Text('Hentikan'),
          ),
        const SizedBox(width: 8),
      ],
    );

    if (showEditor) {
      return _PlanEditor(
        appBar: appBar,
        initialPlan: status?.plan,
        onSaved: () => setState(() => _editing = false),
      );
    }

    return _PlanSchedule(
      appBar: appBar,
      status: status,
      onEdit: () => setState(() => _editing = true),
    );
  }
}

class _PlanEditor extends StatefulWidget {
  const _PlanEditor({
    required this.appBar,
    required this.initialPlan,
    required this.onSaved,
  });

  final PreferredSizeWidget appBar;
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
                          ? Icon(Icons.check_rounded, color: p.matrasTeks)
                          : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(context, focus);
                  },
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
    HapticFeedback.lightImpact();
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

    return Scaffold(
      appBar: widget.appBar,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
          const WorkinSectionHeader(title: 'Gaya split'),
          const SizedBox(height: 12),
          for (var i = 0; i < SplitStyle.values.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _SplitOptionCard(
              style: SplitStyle.values[i],
              selected: _splitStyle == SplitStyle.values[i],
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _splitStyle = SplitStyle.values[i]);
              },
            ),
          ],

          const SizedBox(height: 24),
          WorkinSectionHeader(
            title: 'Hari latihan',
            trailing: Text(
              '${_trainingDays.length} hari/minggu',
              style: textTheme.labelMedium?.copyWith(
                color: p.matrasTeks,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          WorkinWeekdayPicker(
            selectedDays: _trainingDays.toSet(),
            onToggleDay: _toggleDay,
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
            const WorkinSectionHeader(title: 'Fokus per hari'),
            const SizedBox(height: 12),
            WorkinCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < _trainingDays.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                    _CustomDayFocusRow(
                      weekday: _trainingDays[i],
                      focus:
                          _customDayFocus[_trainingDays[i]] ??
                          BodyFocus.fullBody,
                      onTap: () => _pickFocusForDay(_trainingDays[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),
          WorkinCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _offerRestDayMobility = !_offerRestDayMobility);
            },
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.air.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.self_improvement_rounded,
                    size: 20,
                    color: p.air,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tawarkan mobilitas di hari istirahat',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Sesi peregangan opsional 10–15 mnt agar tubuh tetap segar.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: _offerRestDayMobility,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _offerRestDayMobility = v);
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          const WorkinSectionHeader(title: 'Pratinjau minggu ini'),
          const SizedBox(height: 12),
          WorkinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var wd = DateTime.monday; wd <= DateTime.sunday; wd++) ...[
                  if (wd > DateTime.monday)
                    const Divider(height: 1, indent: 16, endIndent: 16),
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
          const WorkinSectionHeader(title: 'Ringkasan 4 minggu'),
          const SizedBox(height: 12),
          WorkinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var week = 1; week <= TrainingPlan.weeks; week++) ...[
                  if (week > 1)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.matrasTeks.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$week',
                            style: numeralStyle(17, color: p.matrasTeks),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Minggu $week',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                weekChange(week),
                                style: textTheme.bodySmall,
                              ),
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
        ],
      ),
      ),
      bottomNavigationBar: WorkinActionBar(
        summaryText: '${_trainingDays.length} hari/mgg · ${_splitStyle.label}',
        child: FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Simpan jadwal' : 'Mulai rencana 4 minggu'),
        ),
      ),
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

  IconData _iconFor(SplitStyle style) => switch (style) {
    SplitStyle.fullBody => Icons.accessibility_new_rounded,
    SplitStyle.upperLower => Icons.swap_vert_rounded,
    SplitStyle.pushPullLegs => Icons.view_column_rounded,
    SplitStyle.hybrid => Icons.bolt_rounded,
    SplitStyle.custom => Icons.tune_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    final borderRadius = BorderRadius.circular(AppRadius.md);

    return Semantics(
      selected: selected,
      button: true,
      label: '${style.label}. ${style.description}',
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color:
              selected
                  ? p.matras.withValues(alpha: isLight ? 0.08 : 0.16)
                  : p.permukaan,
          borderRadius: borderRadius,
          border: Border.all(
            color: selected ? p.matras : p.garis.withValues(alpha: 0.85),
            width: selected ? 1.5 : 1,
          ),
          boxShadow:
              isLight && !selected
                  ? const [
                    BoxShadow(
                      color: Color(0x0A111C17),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ]
                  : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: selected ? p.matras : p.permukaanTinggi,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _iconFor(style),
                      size: 21,
                      color: selected ? p.onMatras : p.tintaPudar,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          style.label,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: selected ? p.matrasTeks : p.tinta,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          style.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: p.matrasTeks,
                      ),
                    ),
                  ],
                ],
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
              Icon(Icons.chevron_right_rounded, size: 20, color: p.tintaPudar),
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

class _PlanSchedule extends StatefulWidget {
  const _PlanSchedule({
    required this.appBar,
    required this.status,
    required this.onEdit,
  });

  final PreferredSizeWidget appBar;
  final PlanStatus status;
  final VoidCallback onEdit;

  @override
  State<_PlanSchedule> createState() => _PlanScheduleState();
}

class _PlanScheduleState extends State<_PlanSchedule> {
  late Set<int> _expandedWeeks;

  @override
  void initState() {
    super.initState();
    _expandedWeeks = {
      widget.status.isFinished
          ? TrainingPlan.weeks
          : widget.status.currentWeek,
    };
  }

  @override
  void didUpdateWidget(covariant _PlanSchedule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status.currentWeek != widget.status.currentWeek) {
      _expandedWeeks.add(widget.status.currentWeek);
    }
  }

  void _toggleWeek(int weekNumber) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_expandedWeeks.add(weekNumber)) {
        _expandedWeeks.remove(weekNumber);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final status = widget.status;
    final plan = status.plan;
    final nextLevel =
        plan.level == Level.lanjutan
            ? null
            : Level.values[plan.level.index + 1];
    final daysSummary = plan.trainingDays
        .map((d) => dayShortNames[d - 1])
        .join(', ');
    final ratio =
        status.totalCount == 0 ? 0.0 : status.doneCount / status.totalCount;

    return Scaffold(
      appBar: widget.appBar,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          WorkinCard(
            radius: AppRadius.lg,
            padding: const EdgeInsets.all(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.matras, p.matrasDeep],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LevelBars(
                      level: plan.level,
                      height: 13,
                      color: p.kunyit,
                      emptyColor: p.onMatras.withValues(alpha: 0.24),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${plan.level.label} · ${plan.splitStyle.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: p.onMatras.withValues(alpha: 0.88),
                        ),
                      ),
                    ),
                    if (!status.isFinished) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: Colors.white.withValues(alpha: 0.14),
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onEdit();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 15,
                                  color: p.onMatras,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Atur jadwal',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: p.onMatras,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            status.isFinished
                                ? 'Program selesai'
                                : 'Minggu ${status.currentWeek} dari ${TrainingPlan.weeks}',
                            style: textTheme.headlineMedium?.copyWith(
                              color: p.onMatras,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${status.doneCount} / ${status.totalCount} sesi selesai',
                            style: textTheme.titleSmall?.copyWith(
                              color: p.kunyit,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Hari latihan: $daysSummary '
                            '(${plan.sessionsPerWeek} sesi/minggu)'
                            '${plan.offerRestDayMobility ? ' · Mobilitas aktif' : ''}',
                            style: textTheme.bodySmall?.copyWith(
                              color: p.onMatras.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    WorkinProgressRing(
                      progress: ratio,
                      size: 74,
                      strokeWidth: 6.5,
                      color: p.kunyit,
                      trackColor: p.onMatras.withValues(alpha: 0.20),
                      semanticLabel:
                          'Progres ${(ratio * 100).round()} persen',
                      child: Text(
                        '${(ratio * 100).round()}%',
                        style: numeralStyle(22, color: p.onMatras),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (status.isFinished) ...[
            const SizedBox(height: 16),
            WorkinCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    nextLevel == null
                        ? 'Kamu sudah di level tertinggi. Ulangi program untuk '
                            'mempertahankan kebugaran.'
                        : 'Kalau minggu terakhir terasa ringan, lanjutkan di level '
                            '${nextLevel.label.toLowerCase()}.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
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
                    const SizedBox(height: 10),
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
              ),
            ),
          ],
          const SizedBox(height: 20),
          for (var wi = 0; wi < status.weeks.length; wi++) ...[
            if (wi > 0) const SizedBox(height: 12),
            _WeekAccordionCard(
              week: status.weeks[wi],
              status: status,
              isCurrentWeek:
                  !status.isFinished &&
                  status.weeks[wi].number == status.currentWeek,
              expanded: _expandedWeeks.contains(status.weeks[wi].number),
              onToggle: () => _toggleWeek(status.weeks[wi].number),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekAccordionCard extends StatelessWidget {
  const _WeekAccordionCard({
    required this.week,
    required this.status,
    required this.isCurrentWeek,
    required this.expanded,
    required this.onToggle,
  });

  final PlanWeek week;
  final PlanStatus status;
  final bool isCurrentWeek;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    final doneFlags = status.done[week.number - 1];
    final weekDone = doneFlags.where((d) => d).length;
    final weekTotal = week.programs.length;
    final allDone = weekTotal > 0 && weekDone == weekTotal;

    return WorkinCard(
      padding: EdgeInsets.zero,
      borderColor: isCurrentWeek ? p.matras : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(AppRadius.md),
              bottom: expanded ? Radius.zero : const Radius.circular(AppRadius.md),
            ),
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color:
                    isCurrentWeek
                        ? p.matras.withValues(alpha: isLight ? 0.07 : 0.16)
                        : null,
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(AppRadius.md - 1),
                  bottom:
                      expanded
                          ? Radius.zero
                          : const Radius.circular(AppRadius.md - 1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          isCurrentWeek
                              ? p.matras
                              : allDone
                              ? p.matrasTeks.withValues(alpha: 0.16)
                              : p.permukaanTinggi,
                      shape: BoxShape.circle,
                    ),
                    child:
                        allDone && !isCurrentWeek
                            ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: p.matrasTeks,
                            )
                            : Text(
                              '${week.number}',
                              style: numeralStyle(
                                18,
                                color:
                                    isCurrentWeek
                                        ? p.onMatras
                                        : p.tinta,
                              ),
                            ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Minggu ${week.number}',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (isCurrentWeek)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: p.matras,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                child: Text(
                                  'Aktif',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    color: p.onMatras,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatShortDate(week.start)} – '
                          '${formatShortDate(week.end.subtract(const Duration(days: 1)))} · '
                          '${weekChange(week.number)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$weekDone/$weekTotal',
                    style: numeralStyle(
                      18,
                      color:
                          allDone || isCurrentWeek
                              ? p.matrasTeks
                              : p.tintaPudar,
                    ),
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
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
              children: [
                const Divider(height: 1),
                for (var i = 0; i < week.programs.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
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
            crossFadeState:
                expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: duration,
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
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
      leading = Icon(Icons.check_circle_rounded, color: p.matrasTeks);
    } else if (skipped) {
      leading = Icon(Icons.remove_circle_outline_rounded, color: p.tintaPudar);
    } else if (isNext) {
      leading = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: p.kunyit.withValues(alpha: 0.22),
          shape: BoxShape.circle,
          border: Border.all(color: p.kunyit, width: 2),
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: p.kunyit,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    } else {
      leading = Icon(Icons.circle_outlined, color: p.garis);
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
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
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
                onPressed: () {
                  HapticFeedback.lightImpact();
                  startWorkout(context, program);
                },
                icon: const Icon(Icons.play_arrow_rounded),
              ),
          ],
        ),
      ),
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
