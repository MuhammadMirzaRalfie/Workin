import 'package:flutter/material.dart';

import '../theme.dart';

/// Angka besar + satuan, dengan keterangan di bawahnya.
class Metric extends StatelessWidget {
  const Metric({
    super.key,
    required this.value,
    required this.label,
    this.unit,
    this.size = 32,
    this.color,
    this.labelColor,
    this.icon,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final String value;
  final String? unit;
  final String label;
  final double size;

  /// Bawaan: warna teks di sekitarnya.
  final Color? color;

  /// Bawaan: tinta pudar.
  final Color? labelColor;

  /// Opsional ikon kecil pendamping label.
  final IconData? icon;

  /// Perataan kolom metrik.
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final resolvedLabelColor = labelColor ?? context.palette.tintaPudar;
    final mainAxisAlignment = switch (crossAxisAlignment) {
      CrossAxisAlignment.center => MainAxisAlignment.center,
      CrossAxisAlignment.end => MainAxisAlignment.end,
      _ => MainAxisAlignment.start,
    };

    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: value,
            style: numeralStyle(size, color: color),
            children: [
              if (unit != null)
                TextSpan(
                  text: ' $unit',
                  style: numeralStyle(
                    size * 0.5,
                    color: resolvedLabelColor,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: mainAxisAlignment,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: resolvedLabelColor),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                style: textTheme.bodySmall?.copyWith(color: resolvedLabelColor),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
