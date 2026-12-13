import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/progression.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Tawaran naik/turun level dari penilaian setelah latihan.
class LevelAdviceCard extends StatelessWidget {
  const LevelAdviceCard({super.key, required this.advice});

  final LevelAdvice advice;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = AppScope.read(context);
    final target = advice.to.label;
    final tintBg = Color.alphaBlend(
      p.kunyit.withValues(alpha: isDark ? 0.14 : 0.10),
      p.permukaan,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tintBg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: p.kunyit.withValues(alpha: 0.42)),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: p.kunyit),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        advice.up
                            ? Icons.trending_up_rounded
                            : Icons.tune_rounded,
                        size: 18,
                        color: p.kunyit,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          advice.up ? 'Siap naik level?' : 'Turun level dulu?',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    advice.up
                        ? '$easySessionsToLevelUp latihan terakhir terasa terlalu '
                            'ringan. Pedoman ACSM menyarankan menambah beban saat '
                            'latihan sudah mudah. Coba level $target.'
                        : '$hardSessionsToLevelDown latihan terakhir terasa terlalu '
                            'berat. Level $target bisa membangun dasar dulu sebelum '
                            'naik lagi.',
                    style: textTheme.bodySmall?.copyWith(
                      color: p.tinta.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          backgroundColor: p.kunyit,
                          foregroundColor: p.onKunyit,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          textStyle: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          state.setLevel(advice.to);
                        },
                        child: Text('Ganti ke $target'),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          foregroundColor: p.tintaPudar,
                        ),
                        onPressed: state.dismissLevelAdvice,
                        child: const Text('Nanti'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
