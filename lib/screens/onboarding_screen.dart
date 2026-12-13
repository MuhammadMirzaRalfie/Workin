import 'package:flutter/material.dart';

import '../data/workout_library.dart';
import '../models/exercise.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/exercise_figure.dart';
import '../widgets/profile_form.dart';
import '../widgets/workin_ui.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<ProfileFormState>();
  late Level _level;
  late int _targetDays;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    _level = state.level;
    _targetDays = state.weeklyTargetDays;
  }

  String get _previewExerciseId => switch (_level) {
    Level.pemula => 'squat',
    Level.menengah => 'push_up',
    Level.lanjutan => 'burpee',
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final entranceDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 340);
    final switchDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const WorkinBrandMark(size: 34, showWordmark: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: p.permukaan,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: p.garis.withValues(alpha: 0.9),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: p.kunyit,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${workoutPrograms.length} program · 100% offline',
                                style: textTheme.labelSmall?.copyWith(
                                  color: p.tintaPudar,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
                duration: entranceDuration,
                curve: Curves.easeOutCubic,
                builder:
                    (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, (1 - value) * 8),
                        child: child,
                      ),
                    ),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [p.matras, p.matrasDeep],
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    boxShadow:
                        isLight
                            ? [
                              BoxShadow(
                                color: p.matrasDeep.withValues(alpha: 0.18),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ]
                            : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'RESEP GERAK HARIAN',
                              style: kickerStyle(context, color: p.kunyit),
                            ),
                          ),
                          Container(
                            width: 54,
                            height: 54,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: ExcludeSemantics(
                              child: AnimatedSwitcher(
                                duration: switchDuration,
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeOutCubic,
                                child: ExerciseFigure(
                                  key: ValueKey(_previewExerciseId),
                                  exerciseId: _previewExerciseId,
                                  color: p.onMatras.withValues(alpha: 0.94),
                                  animate: false,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Olahraga di rumah, tanpa alat.',
                        style: textTheme.displaySmall?.copyWith(
                          color: p.onMatras,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Program berbasis riset. Isi data singkat supaya '
                        'takaran dan kalorinya pas untukmu.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: p.onMatras.withValues(alpha: 0.84),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ProfileForm(
                key: _formKey,
                submitLabel: 'Mulai',
                showSubmitButton: false,
                onSelectionChanged: (level, targetDays) {
                  setState(() {
                    _level = level;
                    _targetDays = targetDays;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: WorkinActionBar(
        summaryText: '${_level.label} · $_targetDays hari per minggu',
        child: FilledButton(
          onPressed: () => _formKey.currentState?.submit(),
          child: const Text('Mulai'),
        ),
      ),
    );
  }
}
