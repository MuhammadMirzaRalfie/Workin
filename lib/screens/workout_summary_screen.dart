import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/workout_session.dart';
import '../services/pr_tracker.dart';
import '../services/stats.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/level_advice_card.dart';
import '../widgets/metric.dart';
import '../widgets/workin_ui.dart';

class WorkoutSummaryScreen extends StatefulWidget {
  const WorkoutSummaryScreen({
    super.key,
    required this.session,
    required this.totalExercises,
  });

  final WorkoutSession session;
  final int totalExercises;

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final session = widget.session;
    final totalExercises = widget.totalExercises;
    final complete = session.exercisesDone >= totalExercises;
    final completionRatio =
        totalExercises > 0
            ? (session.exercisesDone / totalExercises).clamp(0.0, 1.0)
            : 1.0;

    // Ambil versi terbaru dari state supaya penilaian langsung terlihat.
    final effort =
        state.sessions.where((s) => s.id == session.id).firstOrNull?.effort;
    final advice = effort == null ? null : state.levelAdvice;
    final newPrs = detectNewPrs(session, state.sessions);
    final streak = computeStreak(state.sessions, state.now, plan: state.plan);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Hero Celebration Banner
                    WorkinCard(
                      radius: AppRadius.lg,
                      padding: const EdgeInsets.all(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [p.matras, p.matrasDeep],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              WorkinProgressRing(
                                progress: completionRatio,
                                size: 68,
                                strokeWidth: 6,
                                color: p.kunyit,
                                trackColor: Colors.white.withValues(
                                  alpha: 0.18,
                                ),
                                child: Icon(
                                  complete
                                      ? Icons.emoji_events_rounded
                                      : Icons.check_rounded,
                                  size: 30,
                                  color: p.kunyit,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      session.programName.toUpperCase(),
                                      style: kickerStyle(
                                        context,
                                        color: p.kunyit,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      complete
                                          ? 'Latihan selesai'
                                          : 'Latihan tercatat',
                                      style: textTheme.headlineMedium?.copyWith(
                                        color: p.onMatras,
                                        fontSize: 26,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      complete
                                          ? 'Semua gerakan sudah kamu kerjakan.'
                                          : 'Sebagian gerakan dilewati, tapi yang sudah dikerjakan tetap masuk catatan.',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: p.onMatras.withValues(
                                          alpha: 0.8,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Badge streak terkini
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                border: Border.all(
                                  color: p.kunyit.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 15,
                                    color: p.kunyit,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      streak.currentStreak > 0
                                          ? 'Streak ${streak.currentStreak} hari aktif'
                                          : 'Langkah awal streak dimulai',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: p.onMatras,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Divider(color: Colors.white.withValues(alpha: 0.14)),
                          const SizedBox(height: 16),

                          // Metrik utama sesi
                          Row(
                            children: [
                              Expanded(
                                child: Metric(
                                  value: formatNumber(session.calories),
                                  unit: 'kkal',
                                  label: 'kalori terbakar',
                                  size: 36,
                                  color: p.onMatras,
                                  labelColor: p.onMatras.withValues(
                                    alpha: 0.76,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Metric(
                                  value: formatClock(session.durationSeconds),
                                  label: 'durasi',
                                  size: 32,
                                  color: p.onMatras,
                                  labelColor: p.onMatras.withValues(
                                    alpha: 0.76,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Metric(
                                  value:
                                      '${session.exercisesDone}/$totalExercises',
                                  label: 'gerakan',
                                  size: 32,
                                  color: p.onMatras,
                                  labelColor: p.onMatras.withValues(
                                    alpha: 0.76,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // 2. Kartu Rekor Baru (PR) dengan sorotan kunyit lembut
                    if (newPrs.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _NewPrSection(prs: newPrs),
                    ],

                    // 3. Penilaian usaha: 3 kartu taktil sejajar
                    const SizedBox(height: 26),
                    Text('Bagaimana rasanya?', style: textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      'Penilaianmu dipakai untuk menyarankan kapan naik '
                      'atau turun level.',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (var i = 0; i < Effort.values.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(
                            child: _EffortCard(
                              effort: Effort.values[i],
                              selected: effort == Effort.values[i],
                              onTap: () {
                                HapticFeedback.selectionClick();
                                final target = Effort.values[i];
                                state.rateSession(
                                  session.id,
                                  effort == target ? null : target,
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),

                    if (advice != null) ...[
                      const SizedBox(height: 20),
                      LevelAdviceCard(advice: advice),
                    ],
                  ],
                ),
              ),
            ),
            WorkinActionBar(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kembali ke beranda'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EffortCard extends StatelessWidget {
  const _EffortCard({
    required this.effort,
    required this.selected,
    required this.onTap,
  });

  final Effort effort;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (effort) {
    Effort.ringan => Icons.air_rounded,
    Effort.pas => Icons.thumb_up_alt_rounded,
    Effort.berat => Icons.local_fire_department_rounded,
  };

  Color _accent(AppPalette p) => switch (effort) {
    Effort.ringan => p.air,
    Effort.pas => p.matrasTeks,
    Effort.berat => p.kunyit,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final accent = _accent(p);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(AppRadius.md);

    return Semantics(
      button: true,
      selected: selected,
      label: effort.label,
      child: Material(
        color:
            selected
                ? Color.alphaBlend(accent.withValues(alpha: 0.14), p.permukaan)
                : p.permukaan,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? accent : p.garis,
            width: selected ? 1.8 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration:
                reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color:
                            selected
                                ? accent.withValues(alpha: 0.2)
                                : p.permukaanTinggi,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _icon,
                        size: 20,
                        color: selected ? accent : p.tintaPudar,
                      ),
                    ),
                    if (selected)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.permukaan, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  effort.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? p.tinta : p.tintaPudar,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewPrSection extends StatelessWidget {
  const _NewPrSection({required this.prs});

  final List<NewPersonalRecord> prs;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final beatenCount = prs.where((pr) => !pr.isFirstRecord).length;
    final subtitle =
        beatenCount == prs.length
            ? '${prs.length} gerakan melampaui rekor sebelumnya.'
            : '${prs.length} catatan terbaik baru dari sesi ini.';
    final tintBg = Color.alphaBlend(
      p.kunyit.withValues(alpha: 0.14),
      p.permukaan,
    );

    return WorkinCard(
      color: tintBg,
      borderColor: p.kunyit,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.kunyit.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  size: 19,
                  color: p.kunyit,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rekor baru',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: p.kunyit.withValues(alpha: 0.35)),
          const SizedBox(height: 8),
          for (var i = 0; i < prs.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: 8),
              Divider(color: p.kunyit.withValues(alpha: 0.25)),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prs[i].exerciseName,
                        style: textTheme.titleSmall?.copyWith(
                          color: p.tinta,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        prs[i].isFirstRecord
                            ? 'Catatan pertama'
                            : '${prs[i].formattedPreviousBest} → ${prs[i].formattedNewValue}',
                        style: textTheme.bodySmall?.copyWith(
                          color: p.tintaPudar,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  prs[i].formattedNewValue,
                  style: numeralStyle(26, color: p.matrasTeks),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
