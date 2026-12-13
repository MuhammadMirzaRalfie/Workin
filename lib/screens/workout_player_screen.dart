import 'dart:async';
import 'dart:math' as math;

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
import '../widgets/workin_ui.dart';
import 'workout_summary_screen.dart';

void startWorkout(BuildContext context, WorkoutProgram program) {
  Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => WorkoutPlayerScreen(program: program),
    ),
  );
}

/// Aksen warna & label fase untuk athletic stage berkontras tinggi.
({Color accent, Color onAccent, String label}) _phaseLook(
  WorkoutPhase phase,
  int exerciseCount,
  AppPalette p,
) {
  return switch (phase.kind) {
    PhaseKind.ready => (
      accent: p.matrasTeks,
      onAccent: p.onMatras,
      label: 'Bersiap',
    ),
    PhaseKind.sideSwitch => (
      accent: p.air,
      onAccent: p.onAir,
      label: 'Ganti sisi',
    ),
    PhaseKind.rest => (
      accent: p.air,
      onAccent: p.onAir,
      label: phase.isEmomRest ? 'Sisa waktu istirahat' : 'Istirahat',
    ),
    PhaseKind.exercise => switch (phase.step!.kind) {
      StepKind.main => (
        accent: p.kunyit,
        onAccent: p.onKunyit,
        label: 'Gerakan ${phase.number} dari $exerciseCount',
      ),
      StepKind.warmUp => (
        accent: p.matras,
        onAccent: p.onMatras,
        label: 'Pemanasan',
      ),
      StepKind.recovery => (
        accent: p.matras,
        onAccent: p.onMatras,
        label: 'Pemulihan aktif',
      ),
      StepKind.coolDown => (
        accent: p.matras,
        onAccent: p.onMatras,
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
  bool _showingStopDialog = false;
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
    HapticFeedback.lightImpact();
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
    HapticFeedback.selectionClick();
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
    setState(() {
      _paused = true;
      _showingStopDialog = true;
    });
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
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  backgroundColor: context.palette.bahaya,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Akhiri'),
              ),
            ],
          ),
    );

    if (!mounted) return;
    if (stop != true) {
      setState(() {
        _showingStopDialog = false;
        _paused = wasPaused;
      });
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
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final voiceOn = AppScope.of(context).voiceEnabled;
    final phase = _run.isFinished ? _run.phases.last : _run.current;
    final step = phase.step;
    final upcoming = _run.upcomingStep;
    final look = _phaseLook(phase, widget.program.exerciseCount, p);
    final stageBg = isDark ? const Color(0xFF0B120F) : p.latar;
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

    final isRepExercise = phase.kind == PhaseKind.exercise && phase.isReps;
    final String bigNumber =
        isRepExercise
            ? '×${_run.currentValue}'
            : (_run.isFinished ? '0' : '${_run.remaining}');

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
    final segmentFill =
        isRepExercise
            ? (phase.isEmom ? (1.0 - timerProgress).clamp(0.0, 1.0) : 0.5)
            : (1.0 - timerProgress).clamp(0.0, 1.0);
    final showPauseOverlay = _paused && !_showingStopDialog;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmStop();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            isDark || showPauseOverlay
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: stageBg,
          body: Stack(
            children: [
              // Subtle top tonal wash sesuai fase (tanpa banjir warna solid).
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedContainer(
                    duration:
                        reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: const Alignment(0, -0.15),
                        colors: [
                          look.accent.withValues(alpha: isDark ? 0.24 : 0.14),
                          stageBg.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Top phase accent strip 4px.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: AnimatedContainer(
                  duration:
                      reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                  height: 4,
                  color: look.accent,
                ),
              ),

              // Konten utama pemutar.
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compactScreen = constraints.maxHeight < 580;
                    final ringSize = compactScreen ? 124.0 : 154.0;
                    final ringFontSize = compactScreen ? 56.0 : 72.0;

                    final stageContent = Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Story-style segmented progress bar
                          _StoryProgressBar(
                            total: _run.phases.length,
                            currentIndex: _run.phaseIndex,
                            currentFill: segmentFill,
                            activeColor: look.accent,
                            completedColor: p.matrasTeks,
                            trackColor: p.garis,
                          ),
                          const SizedBox(height: 8),

                          // 2. Top bar: Close, Phase Pill, Voice, Pause (1 tombol jeda!)
                          Row(
                            children: [
                              _TopStageIconButton(
                                tooltip: 'Akhiri latihan',
                                icon: Icons.close,
                                onPressed: _confirmStop,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: look.accent.withValues(
                                        alpha: isDark ? 0.22 : 0.16,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                      border: Border.all(
                                        color: look.accent.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: look.accent,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            look.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.labelMedium
                                                ?.copyWith(
                                                  color: p.tinta,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _TopStageIconButton(
                                tooltip:
                                    voiceOn
                                        ? 'Matikan panduan suara'
                                        : 'Nyalakan panduan suara',
                                icon:
                                    voiceOn
                                        ? Icons.volume_up_rounded
                                        : Icons.volume_off_rounded,
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  AppScope.read(
                                    context,
                                  ).setVoiceEnabled(!voiceOn);
                                },
                              ),
                              const SizedBox(width: 6),
                              _TopStageIconButton(
                                tooltip: _paused ? 'Lanjutkan' : 'Jeda',
                                icon:
                                    _paused
                                        ? Icons.play_arrow_rounded
                                        : Icons.pause_rounded,
                                onPressed: _togglePause,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),

                          // 3. Telemetry strip (waktu berjalan & kalori)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 14,
                                  color: p.tintaPudar,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  formatClock(_run.elapsedSeconds),
                                  style: numeralStyle(19, color: p.tintaPudar),
                                ),
                                const Spacer(),
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 14,
                                  color: p.kunyit,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${formatNumber(_run.calories)} kkal',
                                  style: numeralStyle(19, color: p.tintaPudar),
                                ),
                              ],
                            ),
                          ),

                          if (badges.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                for (final badge in badges)
                                  _PhaseBadge(
                                    label: badge,
                                    accent: look.accent,
                                  ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 10),

                          // 4. Athletic Figure Stage (Expanded agar pas di 1 layar tanpa scroll!)
                          if (figureId != null)
                            Expanded(
                              flex: 3,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 320,
                                    maxHeight: 190,
                                    minHeight: 92,
                                  ),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.permukaan,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.lg,
                                      ),
                                      border: Border.all(
                                        color: p.garis.withValues(alpha: 0.9),
                                      ),
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: switchDuration,
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeOutCubic,
                                      child: ExerciseFigure(
                                        key: ValueKey(figureId),
                                        exerciseId: figureId,
                                        color: p.tinta,
                                        animate: !_paused,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            const Spacer(),

                          const SizedBox(height: 12),

                          // 5. Timer Ring / Rep Counter dengan tombol - / + ergonomis
                          _buildCounterStage(
                            context,
                            phase: phase,
                            step: step,
                            bigNumber: bigNumber,
                            isRepExercise: isRepExercise,
                            showAdjust: showAdjust,
                            timerProgress: timerProgress,
                            accent: look.accent,
                            ringSize: ringSize,
                            ringFontSize: ringFontSize,
                          ),

                          const SizedBox(height: 12),

                          // 6. Nama gerakan, cue singkat & pill ganti variasi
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
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.headlineMedium?.copyWith(
                                    fontSize: compactScreen ? 22 : 25,
                                    color: p.tinta,
                                  ),
                                ),
                                if (detail.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    detail,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: p.tintaPudar,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          if (showVariations) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                if (easier != null)
                                  _VariationPillButton(
                                    label: 'Lebih ringan',
                                    semanticsLabel:
                                        'Ganti lebih ringan ke ${easier.name}',
                                    icon: Icons.arrow_downward_rounded,
                                    onPressed:
                                        () => _swapVariation(_run.stepEasier),
                                  ),
                                if (harder != null)
                                  _VariationPillButton(
                                    label: 'Lebih berat',
                                    semanticsLabel:
                                        'Ganti lebih berat ke ${harder.name}',
                                    icon: Icons.arrow_upward_rounded,
                                    onPressed:
                                        () => _swapVariation(_run.stepHarder),
                                  ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 10),

                          // 7. Preview gerakan berikutnya
                          if (phase.kind == PhaseKind.exercise &&
                              upcoming != null) ...[
                            Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: p.permukaanTinggi,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                child: Text(
                                  'Berikutnya: ${upcoming.exercise.name}, ${upcoming.target}',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: p.tintaPudar,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],

                          // 8. Kontrol aksi utama fase
                          _buildControls(phase, p, look.accent, look.onAccent),
                        ],
                      ),
                    );

                    if (constraints.maxHeight < 500) {
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 540),
                          child: IntrinsicHeight(child: stageContent),
                        ),
                      );
                    }
                    return stageContent;
                  },
                ),
              ),

              // Full-screen Pause Overlay tegas terbaca dari lantai.
              if (showPauseOverlay)
                Positioned.fill(
                  child: _PauseOverlay(
                    exerciseTitle: title,
                    elapsedSeconds: _run.elapsedSeconds,
                    calories: _run.calories,
                    onResume: _togglePause,
                    onStop: _confirmStop,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCounterStage(
    BuildContext context, {
    required WorkoutPhase phase,
    required WorkoutStep? step,
    required String bigNumber,
    required bool isRepExercise,
    required bool showAdjust,
    required double timerProgress,
    required Color accent,
    required double ringSize,
    required double ringFontSize,
  }) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    if (isRepExercise) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (showAdjust) ...[
                _ErgonomicAdjustButton(
                  tooltip: 'Kurangi 1 repetisi',
                  icon: Icons.remove_rounded,
                  onPressed:
                      _run.currentValue > 1
                          ? () {
                            HapticFeedback.selectionClick();
                            setState(() => _run.adjustCurrentValue(-1));
                          }
                          : null,
                ),
                const SizedBox(width: 18),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    bigNumber,
                    style: numeralStyle(92, color: p.tinta),
                  ),
                ),
              ),
              if (showAdjust) ...[
                const SizedBox(width: 18),
                _ErgonomicAdjustButton(
                  tooltip: 'Tambah 1 repetisi',
                  icon: Icons.add_rounded,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _run.adjustCurrentValue(1));
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          if (phase.isEmom) ...[
            Text(
              '${formatClock(_run.remaining)} tersisa di menit ini',
              style: textTheme.bodySmall?.copyWith(
                color: p.tintaPudar,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 168,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: timerProgress,
                  minHeight: 4,
                  color: accent,
                  backgroundColor: p.garis,
                ),
              ),
            ),
          ] else
            Text(
              step!.perSide
                  ? 'per sisi · ${formatClock(_run.spentInPhase)} berjalan'
                  : '${formatClock(_run.spentInPhase)} berjalan',
              style: textTheme.bodySmall?.copyWith(color: p.tintaPudar),
            ),
        ],
      );
    }

    // Fase berwaktu: smooth circular progress ring mengelilingi angka timer besar.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showAdjust) ...[
              _ErgonomicAdjustButton(
                tooltip: 'Kurangi 5 detik',
                label: '-5',
                onPressed:
                    _run.remaining > 1
                        ? () {
                          HapticFeedback.selectionClick();
                          setState(() => _run.adjustCurrentValue(-5));
                        }
                        : null,
              ),
              const SizedBox(width: 18),
            ],
            WorkinProgressRing(
              progress: _run.isFinished ? 0 : timerProgress,
              size: ringSize,
              strokeWidth: 8,
              color: accent,
              trackColor: p.garis,
              duration: const Duration(milliseconds: 280),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    bigNumber,
                    style: numeralStyle(ringFontSize, color: p.tinta),
                  ),
                ),
              ),
            ),
            if (showAdjust) ...[
              const SizedBox(width: 18),
              _ErgonomicAdjustButton(
                tooltip: 'Tambah 5 detik',
                label: '+5',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _run.adjustCurrentValue(5));
                },
              ),
            ],
          ],
        ),
        if (!_run.isFinished && phase.isEmom) ...[
          const SizedBox(height: 6),
          Text(
            'Tekan Selesai jika target menit ini tuntas',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: p.tintaPudar),
          ),
        ],
      ],
    );
  }

  Widget _buildControls(
    WorkoutPhase phase,
    AppPalette p,
    Color accent,
    Color onAccent,
  ) {
    const height = Size.fromHeight(56);

    Widget secondary(String text, IconData icon, VoidCallback onPressed) =>
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: height,
              backgroundColor: p.permukaan,
              foregroundColor: p.tinta,
              side: BorderSide(color: p.garis, width: 1.25),
            ),
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(text),
          ),
        );

    Widget primary(
      String text,
      IconData icon,
      VoidCallback onPressed, {
      Color? bg,
      Color? fg,
    }) => Expanded(
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: height,
          backgroundColor: bg ?? p.matras,
          foregroundColor: fg ?? p.onMatras,
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(text),
      ),
    );

    final buttons = switch (phase.kind) {
      PhaseKind.ready => [
        primary('Mulai', Icons.play_arrow_rounded, () => _act(_run.skip)),
      ],
      PhaseKind.sideSwitch => [
        primary(
          'Mulai sisi kanan',
          Icons.skip_next_rounded,
          () => _act(_run.skip),
          bg: p.air,
          fg: p.onAir,
        ),
      ],
      PhaseKind.rest when phase.isEmomRest => [
        primary(
          'Lanjut',
          Icons.skip_next_rounded,
          () => _act(_run.skip),
          bg: p.air,
          fg: p.onAir,
        ),
      ],
      PhaseKind.rest => [
        secondary(
          '+20 dtk',
          Icons.more_time_rounded,
          () {
            HapticFeedback.selectionClick();
            setState(() => _run.extendRest(20));
          },
        ),
        primary(
          'Mulai',
          Icons.skip_next_rounded,
          () => _act(_run.skip),
          bg: p.air,
          fg: p.onAir,
        ),
      ],
      PhaseKind.exercise when phase.isEmom => [
        secondary('Lewati', Icons.skip_next_rounded, () => _act(_run.skip)),
        primary(
          'Selesai',
          Icons.check_rounded,
          () => _act(_run.completeEmomWork),
          bg: accent,
          fg: onAccent,
        ),
      ],
      PhaseKind.exercise when phase.isReps => [
        secondary('Lewati', Icons.skip_next_rounded, () => _act(_run.skip)),
        primary(
          'Selesai',
          Icons.check_rounded,
          () => _act(_run.completeReps),
          bg: accent,
          fg: onAccent,
        ),
      ],
      PhaseKind.exercise => [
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

/// Story-style segmented progress bar (selesai / aktif / tersisa).
class _StoryProgressBar extends StatelessWidget {
  const _StoryProgressBar({
    required this.total,
    required this.currentIndex,
    required this.currentFill,
    required this.activeColor,
    required this.completedColor,
    required this.trackColor,
  });

  final int total;
  final int currentIndex;
  final double currentFill;
  final Color activeColor;
  final Color completedColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 5,
      width: double.infinity,
      child: CustomPaint(
        painter: _StoryProgressPainter(
          total: math.max(1, total),
          currentIndex: currentIndex,
          currentFill: currentFill.clamp(0.0, 1.0),
          activeColor: activeColor,
          completedColor: completedColor,
          trackColor: trackColor,
        ),
      ),
    );
  }
}

class _StoryProgressPainter extends CustomPainter {
  const _StoryProgressPainter({
    required this.total,
    required this.currentIndex,
    required this.currentFill,
    required this.activeColor,
    required this.completedColor,
    required this.trackColor,
  });

  final int total;
  final int currentIndex;
  final double currentFill;
  final Color activeColor;
  final Color completedColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gap = total > 24 ? 2.0 : 3.5;
    final totalGap = gap * (total - 1);
    final segWidth = math.max(2.0, (size.width - totalGap) / total);
    final radius = Radius.circular(size.height / 2);

    final trackPaint = Paint()..color = trackColor;
    final donePaint = Paint()..color = completedColor;
    final activePaint = Paint()..color = activeColor;

    for (var i = 0; i < total; i++) {
      final left = i * (segWidth + gap);
      final rect = Rect.fromLTWH(left, 0, segWidth, size.height);
      final rrect = RRect.fromRectAndRadius(rect, radius);

      if (i < currentIndex) {
        canvas.drawRRect(rrect, donePaint);
      } else if (i == currentIndex) {
        canvas.drawRRect(rrect, trackPaint);
        final fillW = math.max(size.height, segWidth * currentFill);
        final activeRect = Rect.fromLTWH(
          left,
          0,
          math.min(segWidth, fillW),
          size.height,
        );
        canvas.drawRRect(RRect.fromRectAndRadius(activeRect, radius), activePaint);
      } else {
        canvas.drawRRect(rrect, trackPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_StoryProgressPainter old) =>
      old.total != total ||
      old.currentIndex != currentIndex ||
      old.currentFill != currentFill ||
      old.activeColor != activeColor ||
      old.completedColor != completedColor ||
      old.trackColor != trackColor;
}

class _TopStageIconButton extends StatelessWidget {
  const _TopStageIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      style: IconButton.styleFrom(
        backgroundColor: p.permukaan,
        foregroundColor: p.tinta,
        side: BorderSide(color: p.garis),
        shape: const CircleBorder(),
      ),
      icon: Icon(icon, size: 20),
      onPressed: onPressed,
    );
  }
}

class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        border: Border.all(color: accent.withValues(alpha: 0.36)),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: p.tinta,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ErgonomicAdjustButton extends StatelessWidget {
  const _ErgonomicAdjustButton({
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.label,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onPressed != null;
    final fg = enabled ? p.tinta : p.tintaPudar.withValues(alpha: 0.4);

    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: enabled ? p.permukaan : p.permukaanTinggi,
          shape: CircleBorder(
            side: BorderSide(
              color: enabled ? p.garis : p.garis.withValues(alpha: 0.5),
              width: 1.25,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child:
                    icon != null
                        ? Icon(icon, size: 22, color: fg)
                        : Text(
                          label ?? '',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: fg, fontWeight: FontWeight.w800),
                        ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VariationPillButton extends StatelessWidget {
  const _VariationPillButton({
    required this.label,
    required this.semanticsLabel,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final String semanticsLabel;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Tooltip(
        message: semanticsLabel,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            backgroundColor: p.permukaanTinggi,
            foregroundColor: p.tinta,
            minimumSize: const Size(44, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: StadiumBorder(side: BorderSide(color: p.garis)),
            textStyle: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          onPressed: onPressed,
          icon: Icon(icon, size: 15, color: p.matrasTeks),
          label: Text(label),
        ),
      ),
    );
  }
}

/// Overlay jeda layar penuh berkontras tinggi yang terbaca dari lantai.
class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.exerciseTitle,
    required this.elapsedSeconds,
    required this.calories,
    required this.onResume,
    required this.onStop,
  });

  final String exerciseTitle;
  final int elapsedSeconds;
  final double calories;
  final VoidCallback onResume;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return ColoredBox(
      color: const Color(0xF00B120F),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: p.kunyit.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                    border: Border.all(color: p.kunyit, width: 2),
                  ),
                  child: Icon(
                    Icons.pause_rounded,
                    size: 36,
                    color: p.kunyit,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Dijeda',
                textAlign: TextAlign.center,
                style: textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontSize: 40,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                exerciseTitle,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      formatClock(elapsedSeconds),
                      style: numeralStyle(26, color: Colors.white),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '·',
                        style: textTheme.titleLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                    Text(
                      '${formatNumber(calories)} kkal',
                      style: numeralStyle(26, color: p.kunyit),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(58),
                  backgroundColor: p.kunyit,
                  foregroundColor: p.onKunyit,
                ),
                onPressed: onResume,
                icon: const Icon(Icons.play_arrow_rounded, size: 24),
                label: const Text('Lanjutkan'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                ),
                onPressed: onStop,
                icon: const Icon(Icons.stop_rounded, size: 20),
                label: const Text('Akhiri sesi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
