import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// Grafik batang bersih dengan animasi tinggi, garis referensi rata-rata,
/// kapsul atas membulat, dan tooltip interaktif saat diketuk.
class ActivityBarChart extends StatefulWidget {
  const ActivityBarChart({
    super.key,
    required this.items,
    this.height = 112,
    this.showValues = true,
    this.referenceValue,
  });

  final List<ActivityBarItem> items;
  final double height;
  final bool showValues;

  /// Garis referensi opsional (mis. target). Jika null, dihitung rata-rata otomatis.
  final double? referenceValue;

  @override
  State<ActivityBarChart> createState() => _ActivityBarChartState();
}

class _ActivityBarChartState extends State<ActivityBarChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(ActivityBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null && _selectedIndex! >= widget.items.length) {
      _selectedIndex = null;
    }
  }

  void _toggleBar(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  double? _computeReference(double maxValue) {
    if (maxValue <= 0) return null;
    if (widget.referenceValue != null) {
      final ref = widget.referenceValue!;
      return ref > 0 && ref < maxValue ? ref : null;
    }
    final nonZero = widget.items.where((i) => i.value > 0).toList();
    if (nonZero.length < 2) return null;
    final avg =
        nonZero.fold<double>(0, (s, i) => s + i.value) / nonZero.length;
    if ((maxValue - avg).abs() < 1e-6) return null;
    return avg;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final items = widget.items;
    final maxValue = items.fold<double>(
      0,
      (m, item) => item.value > m ? item.value : m,
    );
    final refValue = _computeReference(maxValue);
    final refFraction =
        refValue != null && maxValue > 0
            ? (refValue / maxValue).clamp(0.08, 0.94)
            : null;
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    final selectedItem =
        _selectedIndex != null && _selectedIndex! < items.length
            ? items[_selectedIndex!]
            : null;
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 380);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.showValues && selectedItem != null) ...[
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: p.tinta,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                selectedItem.semanticLabel ??
                    '${selectedItem.label}: ${selectedItem.value > 0 ? selectedItem.valueText : '0'}',
                style: labelStyle?.copyWith(
                  color: p.latar,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
            ),
          ),
        ],
        Stack(
          children: [
            if (refFraction != null)
              Positioned(
                left: 0,
                right: 0,
                top: (widget.showValues ? 22.0 : 0.0),
                height: widget.height,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ReferenceLinePainter(
                      fractionFromBottom: refFraction,
                      color: p.tintaPudar.withValues(alpha: 0.28),
                    ),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _BarColumn(
                      item: items[i],
                      maxValue: maxValue,
                      height: widget.height,
                      showValues: widget.showValues,
                      selected: _selectedIndex == i,
                      duration: animDuration,
                      labelStyle: labelStyle,
                      onTap: () => _toggleBar(i),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({
    required this.item,
    required this.maxValue,
    required this.height,
    required this.showValues,
    required this.selected,
    required this.duration,
    required this.labelStyle,
    required this.onTap,
  });

  final ActivityBarItem item;
  final double maxValue;
  final double height;
  final bool showValues;
  final bool selected;
  final Duration duration;
  final TextStyle? labelStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasValue = maxValue > 0 && item.value > 0;
    final targetHeight =
        hasValue ? (height * (item.value / maxValue)).clamp(8.0, height) : 3.0;
    final barColor =
        !hasValue
            ? p.garis
            : selected
            ? p.matras
            : item.highlighted
            ? p.kunyit
            : p.matrasTeks;

    return Semantics(
      button: true,
      selected: selected,
      label:
          item.semanticLabel ??
          '${item.label}: ${item.value > 0 ? item.valueText : '0'}',
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showValues)
                  SizedBox(
                    height: 22,
                    child: Center(
                      child:
                          selected
                              ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: p.tinta,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    hasValue ? item.valueText : '0',
                                    style: numeralStyle(12.5, color: p.latar),
                                  ),
                                ),
                              )
                              : hasValue
                              ? FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.valueText,
                                  style: numeralStyle(
                                    13.5,
                                    color:
                                        item.highlighted
                                            ? p.tinta
                                            : p.tintaPudar,
                                  ),
                                ),
                              )
                              : null,
                    ),
                  ),
                SizedBox(
                  height: height,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: targetHeight),
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      builder: (context, animatedHeight, _) {
                        return Container(
                          height: animatedHeight,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius:
                                hasValue
                                    ? const BorderRadius.vertical(
                                      top: Radius.circular(6),
                                      bottom: Radius.circular(2),
                                    )
                                    : BorderRadius.circular(1.5),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle?.copyWith(
                    color:
                        selected || item.highlighted ? p.tinta : p.tintaPudar,
                    fontWeight:
                        selected || item.highlighted
                            ? FontWeight.w800
                            : FontWeight.w600,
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

class _ReferenceLinePainter extends CustomPainter {
  const _ReferenceLinePainter({
    required this.fractionFromBottom,
    required this.color,
  });

  final double fractionFromBottom;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * (1 - fractionFromBottom);
    final paint =
        Paint()
          ..color = color
          ..strokeWidth = 1;
    const dashWidth = 4.0;
    const dashSpace = 4.0;
    var x = 0.0;
    while (x < size.width) {
      final end = (x + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(_ReferenceLinePainter old) =>
      old.fractionFromBottom != fractionFromBottom || old.color != color;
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
