import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../theme.dart';

/// Level sebagai bar sinyal pill: 1 bar = Pemula, 3 bar = Lanjutan.
class LevelBars extends StatelessWidget {
  const LevelBars({
    super.key,
    required this.level,
    this.color,
    this.emptyColor,
    this.height = 14,
    this.showLabel = false,
    this.labelColor,
  });

  final Level level;

  /// Bawaan: hijau matras untuk teks.
  final Color? color;

  /// Bawaan: warna garis.
  final Color? emptyColor;
  final double height;
  final bool showLabel;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final filled = level.index + 1;
    final activeColor = color ?? context.palette.matrasTeks;
    final inactiveColor = emptyColor ?? context.palette.garis;
    final barWidth = (height * 0.32).clamp(3.5, 8.0);
    const heightRatios = [0.42, 0.71, 1.0];

    final bars = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < Level.values.length; i++)
          Padding(
            padding: EdgeInsets.only(right: i < Level.values.length - 1 ? 2.5 : 0),
            child: Container(
              width: barWidth,
              height: height * heightRatios[i],
              decoration: BoxDecoration(
                color: i < filled ? activeColor : inactiveColor,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      label: 'Level ${level.label}',
      child: ExcludeSemantics(
        child:
            showLabel
                ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    bars,
                    const SizedBox(width: 6),
                    Text(
                      level.label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: labelColor ?? activeColor,
                      ),
                    ),
                  ],
                )
                : bars,
      ),
    );
  }
}
