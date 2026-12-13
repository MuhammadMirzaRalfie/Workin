import 'package:flutter/material.dart';

import '../services/stats.dart';
import '../theme.dart';
import '../utils/format.dart';

/// Metrik yang dapat ditampilkan pada grafik batang aktivitas.
enum ActivityMetric {
  sessions('Sesi', 'sesi'),
  minutes('Menit', 'mnt'),
  calories('Kalori', 'kkal');

  const ActivityMetric(this.label, this.unit);

  final String label;
  final String unit;

  double valueOf(ActivityTotal total) => switch (this) {
    ActivityMetric.sessions => total.sessions.toDouble(),
    ActivityMetric.minutes => total.minutes.toDouble(),
    ActivityMetric.calories => total.calories,
  };

  String formatValue(ActivityTotal total) => switch (this) {
    ActivityMetric.sessions => '${total.sessions}',
    ActivityMetric.minutes => '${total.minutes}',
    ActivityMetric.calories => formatNumber(total.calories),
  };
}

/// Satu batang data pada [ActivityBarChart].
class ActivityBarItem {
  const ActivityBarItem({
    required this.label,
    required this.value,
    required this.valueText,
    this.highlighted = false,
    this.semanticLabel,
  });

  final String label;
  final double value;
  final String valueText;
  final bool highlighted;
  final String? semanticLabel;
}

/// Grafik batang bersih untuk tren mingguan maupun bulanan.
class ActivityBarChart extends StatelessWidget {
  const ActivityBarChart({
    super.key,
    required this.items,
    this.height = 112,
    this.showValues = true,
  });

  final List<ActivityBarItem> items;
  final double height;
  final bool showValues;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final maxValue = items.fold<double>(
      0,
      (m, item) => item.value > m ? item.value : m,
    );
    final labelStyle = Theme.of(context).textTheme.labelSmall;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final item in items)
          Expanded(
            child: Semantics(
              label:
                  item.semanticLabel ??
                  '${item.label}: ${item.value > 0 ? item.valueText : '0'}',
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showValues)
                        SizedBox(
                          height: 18,
                          child:
                              item.value > 0
                                  ? FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      item.valueText,
                                      style: numeralStyle(
                                        14,
                                        color: p.tintaPudar,
                                      ),
                                    ),
                                  )
                                  : null,
                        ),
                      SizedBox(
                        height: height,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor:
                                maxValue == 0 || item.value == 0
                                    ? 0.05
                                    : (item.value / maxValue).clamp(0.08, 1.0),
                            widthFactor: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color:
                                    item.value == 0
                                        ? p.garis
                                        : item.highlighted
                                        ? p.kunyit
                                        : p.matrasTeks,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle?.copyWith(
                          color: item.highlighted ? p.tinta : p.tintaPudar,
                          fontWeight:
                              item.highlighted ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Grafik batang Senin–Minggu berdasarkan metrik harian (default kalori).
class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({
    super.key,
    required this.days,
    required this.todayIndex,
    this.height = 90,
    this.showValues = false,
    this.metric = ActivityMetric.calories,
  });

  final List<ActivityTotal> days;
  final int todayIndex;
  final double height;
  final bool showValues;
  final ActivityMetric metric;

  @override
  Widget build(BuildContext context) {
    return ActivityBarChart(
      height: height,
      showValues: showValues,
      items: [
        for (var i = 0; i < days.length; i++)
          ActivityBarItem(
            label: dayInitials[i],
            value: metric.valueOf(days[i]),
            valueText: metric.formatValue(days[i]),
            highlighted: i == todayIndex,
            semanticLabel:
                '${dayShortNames[i]}: ${metric.formatValue(days[i])} ${metric.unit}',
          ),
      ],
    );
  }
}
