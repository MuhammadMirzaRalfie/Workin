import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/exercise.dart';
import '../models/workout_session.dart';
import '../services/voice_coach.dart';
import '../services/workout_run.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/exercise_figure.dart';
import 'workout_summary_screen.dart';

void startWorkout(BuildContext context, WorkoutProgram program) {
  Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => WorkoutPlayerScreen(program: program),
    ),
  );
}

/// Warna penuh per fase, supaya fase terbaca dari sudut mata.
({Color background, Color foreground, String label}) _phaseLook(
  WorkoutPhase phase,
  int exerciseCount,
  AppPalette p,
) {
  return switch (phase.kind) {
    PhaseKind.ready => (
      background: p.latar,
      foreground: p.tinta,
      label: 'Bersiap',
    ),
    PhaseKind.sideSwitch => (
      background: p.air,
      foreground: p.onAir,
      label: 'Ganti sisi',
    ),
    PhaseKind.rest => (
      background: p.air,
      foreground: p.onAir,
      label: phase.isEmomRest ? 'Sisa waktu istirahat' : 'Istirahat',
    ),
    PhaseKind.exercise => switch (phase.step!.kind) {
      StepKind.main => (
        background: p.kunyit,
        foreground: p.onKunyit,
        label: 'Gerakan ${phase.number} dari $exerciseCount',
      ),
      StepKind.warmUp => (
        background: p.matras,
        foreground: p.onMatras,
        label: 'Pemanasan',
      ),
      StepKind.recovery => (
        background: p.matras,
        foreground: p.onMatras,
        label: 'Pemulihan aktif',
      ),
      StepKind.coolDown => (
        background: p.matras,
        foreground: p.onMatras,
        label: 'Pendinginan',
      ),
    },
  };
}

class WorkoutPlayerScreen extends StatefulWidget {
  const WorkoutPlayerScreen({super.key, required this.program});

  final WorkoutProgram program;

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  /// Latihan di bawah durasi ini tidak disimpan saat diakhiri lebih awal.
  static const _minSavedSeconds = 60;

  late final WorkoutRun _run;
  late final Speaker _speaker;
  late final DateTime _startedAt;
  Timer? _timer;
  bool _paused = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    _run = WorkoutRun(widget.program, weightKg: state.weightKg ?? 60);
    _speaker = state.speaker;
    _startedAt = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    _keepScreenOn(true);
    _say(startCue(_run));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _keepScreenOn(false);
    // Biarkan ucapan "Latihan selesai" tuntas saat pindah ke ringkasan.
    if (!_run.isFinished) _speaker.stop();
    super.dispose();
  }

  /// Ucapkan isyarat jika panduan suara menyala.
  void _say(String? text) {
    if (text != null && AppScope.read(context).voiceEnabled) {
      _speaker.speak(text);
    }
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) _speaker.stop();
  }

  /// Layar tetap menyala selama latihan berlangsung.
  Future<void> _keepScreenOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {
      // Tidak tersedia (mis. saat tes); latihan tetap bisa jalan.
    }
  }

  void _onTick() {
    if (_paused || _finishing) return;
    final before = _run.phaseIndex;
    setState(_run.tick);
    _say(voiceCue(_run, phaseChanged: _run.phaseIndex != before));
    if (_run.isFinished) {
      _finish();
    } else if (_run.phaseIndex != before) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.click);
    } else if ((!_run.current.isReps || _run.current.isEmom) &&
        _run.remaining <= 3) {
      HapticFeedback.selectionClick();
    }
  }

  void _act(void Function() action) {
    final before = _run.phaseIndex;
    setState(action);
    if (_run.phaseIndex != before) {
      _say(voiceCue(_run, phaseChanged: true));
    }
    if (_run.isFinished) _finish();
  }

  void _swapVariation(Exercise? Function() swapper) {
    final swapped = swapper();
    if (swapped == null) return;
    setState(() {});
    HapticFeedback.selectionClick();
    _say(swapCue(swapped));
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    _timer?.cancel();

    final session = WorkoutSession(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      programId: widget.program.id,
      programName: widget.program.name,
      startedAt: _startedAt,
      durationSeconds: _run.elapsedSeconds,
      calories: _run.calories,
      exercisesDone: _run.exercisesDone,
      focus: widget.program.focus,
      records: _run.records,
    );
    await AppScope.read(context).addSession(session);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder:
            (_) => WorkoutSummaryScreen(
              session: session,
              totalExercises: widget.program.exerciseCount,
            ),
      ),
    );
  }

  Future<void> _confirmStop() async {
    final wasPaused = _paused;
    setState(() => _paused = true);
    _speaker.stop();
    final canSave = _run.elapsedSeconds >= _minSavedSeconds;

    final stop = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Akhiri latihan?'),
            content: Text(
              canSave
                  ? 'Gerakan yang sudah kamu lakukan tetap dicatat.'
                  : 'Latihan di bawah 1 menit tidak dicatat.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Lanjutkan'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Akhiri'),
              ),
            ],
          ),
    );

    if (!mounted) return;
    if (stop != true) {
      setState(() => _paused = wasPaused);
      return;
    }
    if (canSave) {
      await _finish();
    } else {
      _timer?.cancel();
      Navigator.of(context).pop();
    }
  }

  List<String> _phaseBadges(WorkoutPhase phase) {
    final badges = <String>[];
    if (phase.isTabata && phase.totalRounds > 0) {
      badges.add('Tabata · Ronde ${phase.roundNumber}/${phase.totalRounds}');
    } else if ((phase.isEmom || phase.isEmomRest) && phase.totalRounds > 0) {
      badges.add('EMOM · Menit ${phase.roundNumber}/${phase.totalRounds}');
    }
    if (phase.kind == PhaseKind.sideSwitch) {
      badges.add('Ganti sisi kanan');
    } else if (phase.kind == PhaseKind.exercise &&
        phase.side != ExerciseSide.none) {
      badges.add(phase.side.label);
    }
    return badges;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final voiceOn = AppScope.of(context).voiceEnabled;
    final phase = _run.isFinished ? _run.phases.last : _run.current;
    final step = phase.step;
    final upcoming = _run.upcomingStep;
    final look = _phaseLook(
      phase,
      widget.program.exerciseCount,
      context.palette,
    );
    final fg = look.foreground;
    final fgSoft = fg.withValues(alpha: 0.76);
    final badges = _phaseBadges(phase);

    // Saat istirahat/bersiap, peragakan gerakan berikutnya; saat ganti sisi,
    // tetap tampilkan gerakan aktif.
    final figureStep =
        (phase.kind == PhaseKind.exercise ||
                phase.kind == PhaseKind.sideSwitch)
            ? step
            : upcoming;
    final figureId =
        figureStep != null && ExerciseFigure.hasPose(figureStep.exercise.id)
            ? figureStep.exercise.id
            : null;

    final String bigNumber;
    if (phase.kind == PhaseKind.exercise && phase.isReps) {
      bigNumber = '×${_run.currentValue}';
    } else {
      bigNumber = _run.isFinished ? '0' : '${_run.remaining}';
    }

    final showAdjust =
        !_run.isFinished &&
        phase.kind == PhaseKind.exercise &&
        phase.isMain &&
        (phase.isReps || !phase.isEmom);
    final easier = _run.easierExercise;
    final harder = _run.harderExercise;
    final showVariations =
        !_run.isFinished &&
        phase.kind == PhaseKind.exercise &&
        phase.isMain &&
        (easier != null || harder != null);

    final String title;
    final String detail;
    switch (phase.kind) {
      case PhaseKind.exercise:
        title = step!.exercise.name;
        detail = step.exercise.cue;
      case PhaseKind.sideSwitch:
        title = step!.exercise.name;
        detail = 'Siapkan posisi sisi kanan sebelum hitung mundur habis.';
      case PhaseKind.ready || PhaseKind.rest:
        title =
            upcoming == null
                ? 'Hampir selesai'
                : 'Berikutnya: ${upcoming.exercise.name}';
        detail = upcoming?.exercise.cue ?? '';
    }

    final switchDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);
    final phaseTotal = _run.currentPhaseSeconds;
    final timerProgress =
        phaseTotal > 0 ? (_run.remaining / phaseTotal).clamp(0.0, 1.0) : 0.0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmStop();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            fg.computeLuminance() > 0.5
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          color: look.background,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Akhiri latihan',
                          color: fg,
                          icon: const Icon(Icons.close),
                          onPressed: _confirmStop,
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: _run.progress,
                              minHeight: 4,
                              color: fg,
                              backgroundColor: fg.withValues(alpha: 0.18),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip:
                              voiceOn
                                  ? 'Matikan panduan suara'
                                  : 'Nyalakan panduan suara',
                          color: fg,
                          icon: Icon(
                            voiceOn
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                          ),
                          onPressed:
                              () => AppScope.read(
                                context,
                              ).setVoiceEnabled(!voiceOn),
                        ),
                        IconButton(
                          tooltip: _paused ? 'Lanjut' : 'Jeda',
                          color: fg,
                          icon: Icon(
                            _paused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                          ),
                          onPressed: _togglePause,
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Text(
                            formatClock(_run.elapsedSeconds),
                            style: numeralStyle(20, color: fgSoft),
                          ),
                          const Spacer(),
                          if (_paused)
                            Text(
                              'Dijeda',
                              style: textTheme.titleSmall?.copyWith(color: fg),
                            ),
                          const Spacer(),
                          Text(
                            '${formatNumber(_run.calories)} kkal',
                            style: numeralStyle(20, color: fgSoft),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                look.label,
                                style: textTheme.titleMedium?.copyWith(
                                  color: fg,
                                ),
                              ),
                              if (badges.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    for (final badge in badges)
                                      _PhaseBadge(label: badge, fg: fg),
                                  ],
                                ),
                              ],
                              if (figureId != null) ...[
                                const SizedBox(height: 12),
                                AnimatedSwitcher(
                                  duration: switchDuration,
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeOutCubic,
                                  child: SizedBox(
                                    key: ValueKey(figureId),
                                    width: 240,
                                    height: 140,
                                    child: ExerciseFigure(
                                      exerciseId: figureId,
                                      color: fg,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              if (showAdjust)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _QuickAdjustButton(
                                      tooltip:
                                          phase.isReps
                                              ? 'Kurangi 1 repetisi'
                                              : 'Kurangi 5 detik',
                                      fg: fg,
                                      icon:
                                          phase.isReps
                                              ? Icons.remove_rounded
                                              : null,
                                      label: phase.isReps ? null : '-5',
                                      onPressed:
                                          (phase.isReps
                                                  ? _run.currentValue > 1
                                                  : _run.remaining > 1)
                                              ? () => setState(
                                                () => _run.adjustCurrentValue(
                                                  phase.isReps ? -1 : -5,
                                                ),
                                              )
                                              : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          bigNumber,
                                          style: numeralStyle(
                                            figureId != null ? 116 : 156,
                                            color: fg,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    _QuickAdjustButton(
                                      tooltip:
                                          phase.isReps
                                              ? 'Tambah 1 repetisi'
                                              : 'Tambah 5 detik',
                                      fg: fg,
                                      icon:
                                          phase.isReps
                                              ? Icons.add_rounded
                                              : null,
                                      label: phase.isReps ? null : '+5',
                                      onPressed:
                                          () => setState(
                                            () => _run.adjustCurrentValue(
                                              phase.isReps ? 1 : 5,
                                            ),
                                          ),
                                    ),
                                  ],
                                )
                              else
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    bigNumber,
                                    style: numeralStyle(
                                      figureId != null ? 124 : 164,
                                      color: fg,
                                    ),
                                  ),
                                ),
                              if (phase.kind == PhaseKind.exercise &&
                                  phase.isReps &&
                                  phase.isEmom) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '${formatClock(_run.remaining)} tersisa di menit ini',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: fgSoft,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: 160,
                                  child: LinearProgressIndicator(
                                    value: timerProgress,
                                    minHeight: 3,
                                    color: fg,
                                    backgroundColor: fg.withValues(alpha: 0.18),
                                  ),
                                ),
                              ] else if (phase.kind == PhaseKind.exercise &&
                                  phase.isReps)
                                Text(
                                  step!.perSide
                                      ? 'per sisi, ${formatClock(_run.spentInPhase)} berjalan'
                                      : '${formatClock(_run.spentInPhase)} berjalan',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: fgSoft,
                                  ),
                                )
                              else if (!_run.isFinished) ...[
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: SizedBox(
                                    width: 160,
                                    child: LinearProgressIndicator(
                                      value: timerProgress,
                                      minHeight: 3,
                                      color: fg,
                                      backgroundColor: fg.withValues(
                                        alpha: 0.18,
                                      ),
                                    ),
                                  ),
                                ),
                                if (phase.isEmom) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Tekan Selesai jika target menit ini tuntas',
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: fgSoft,
                                    ),
                                  ),
                                ],
                              ],
                              const SizedBox(height: 20),
                              AnimatedSwitcher(
                                duration: switchDuration,
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeOutCubic,
                                child: Column(
                                  key: ValueKey('$title|$detail'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      title,
                                      textAlign: TextAlign.center,
                                      style: textTheme.headlineMedium?.copyWith(
                                        color: fg,
                                      ),
                                    ),
                                    if (detail.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        detail,
                                        textAlign: TextAlign.center,
                                        style: textTheme.bodyLarge?.copyWith(
                                          color: fgSoft,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (showVariations) ...[
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    if (easier != null)
                                      _VariationButton(
                                        label: 'Lebih ringan',
                                        semanticsLabel:
                                            'Ganti lebih ringan ke ${easier.name}',
                                        icon: Icons.arrow_downward_rounded,
                                        fg: fg,
                                        onPressed:
                                            () => _swapVariation(
                                              _run.stepEasier,
                                            ),
                                      ),
                                    if (harder != null)
                                      _VariationButton(
                                        label: 'Lebih berat',
                                        semanticsLabel:
                                            'Ganti lebih berat ke ${harder.name}',
                                        icon: Icons.arrow_upward_rounded,
                                        fg: fg,
                                        onPressed:
                                            () => _swapVariation(
                                              _run.stepHarder,
                                            ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (phase.kind == PhaseKind.exercise && upcoming != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: Text(
                          'Berikutnya: ${upcoming.exercise.name}, ${upcoming.target}',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(color: fgSoft),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: _buildControls(phase, fg, look.background),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControls(WorkoutPhase phase, Color fg, Color bg) {
    const height = Size.fromHeight(64);
    Widget secondary(String text, IconData icon, VoidCallback onPressed) =>
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: height,
              foregroundColor: fg,
              side: BorderSide(color: fg, width: 1.5),
            ),
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(text),
          ),
        );
    Widget primary(String text, IconData icon, VoidCallback onPressed) =>
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: height,
              backgroundColor: fg,
              foregroundColor: bg,
            ),
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(text),
          ),
        );

    final buttons = switch (phase.kind) {
      PhaseKind.ready => [
        primary('Mulai', Icons.skip_next_rounded, () => _act(_run.skip)),
      ],
      PhaseKind.sideSwitch => [
        primary(
          'Mulai sisi kanan',
          Icons.skip_next_rounded,
          () => _act(_run.skip),
        ),
      ],
      PhaseKind.rest when phase.isEmomRest => [
        primary('Lanjut', Icons.skip_next_rounded, () => _act(_run.skip)),
      ],
      PhaseKind.rest => [
        secondary(
          '+20 dtk',
          Icons.more_time_rounded,
          () => setState(() => _run.extendRest(20)),
        ),
        primary('Mulai', Icons.skip_next_rounded, () => _act(_run.skip)),
      ],
      PhaseKind.exercise when phase.isEmom => [
        secondary('Lewati', Icons.skip_next_rounded, () => _act(_run.skip)),
        primary(
          'Selesai',
          Icons.check_rounded,
          () => _act(_run.completeEmomWork),
        ),
      ],
      PhaseKind.exercise when phase.isReps => [
        secondary('Lewati', Icons.skip_next_rounded, () => _act(_run.skip)),
        primary('Selesai', Icons.check_rounded, () => _act(_run.completeReps)),
      ],
      PhaseKind.exercise => [
        primary(
          _paused ? 'Lanjut' : 'Jeda',
          _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          _togglePause,
        ),
        secondary('Lewati', Icons.skip_next_rounded, () => _act(_run.skip)),
      ],
    };

    return Row(
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          buttons[i],
        ],
      ],
    );
  }
}

class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({required this.label, required this.fg});

  final String label;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.14),
        border: Border.all(color: fg.withValues(alpha: 0.32)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
      ),
    );
  }
}

class _QuickAdjustButton extends StatelessWidget {
  const _QuickAdjustButton({
    required this.tooltip,
    required this.fg,
    required this.onPressed,
    this.icon,
    this.label,
  });

  final String tooltip;
  final Color fg;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled ? fg : fg.withValues(alpha: 0.35);
    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            maximumSize: const Size(52, 48),
            padding: EdgeInsets.zero,
            foregroundColor: color,
            disabledForegroundColor: fg.withValues(alpha: 0.35),
            side: BorderSide(
              color:
                  enabled
                      ? fg.withValues(alpha: 0.55)
                      : fg.withValues(alpha: 0.22),
              width: 1.25,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: onPressed,
          child:
              icon != null
                  ? Icon(icon, size: 22)
                  : Text(
                    label ?? '',
                    style: Theme.of(
                      context,
                    ).textTheme.labelMedium?.copyWith(color: color),
                  ),
        ),
      ),
    );
  }
}

class _VariationButton extends StatelessWidget {
  const _VariationButton({
    required this.label,
    required this.semanticsLabel,
    required this.icon,
    required this.fg,
    required this.onPressed,
  });

  final String label;
  final String semanticsLabel;
  final IconData icon;
  final Color fg;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Tooltip(
        message: semanticsLabel,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            foregroundColor: fg,
            side: BorderSide(color: fg.withValues(alpha: 0.5), width: 1.25),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: Theme.of(context).textTheme.labelMedium,
          ),
          onPressed: onPressed,
          icon: Icon(icon, size: 16),
          label: Text(label),
        ),
      ),
    );
  }
}
