import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/weight_entry.dart';
import '../theme.dart';
import '../utils/format.dart';

/// Grafik garis berat badan dengan kurva spline halus, area gradasi lembut,
/// dan tooltip pill kontras saat disentuh/digeser.
class WeightChart extends StatefulWidget {
  const WeightChart({super.key, required this.entries, this.height = 148});

  /// Terlama di depan, minimal 2.
  final List<WeightEntry> entries;
  final double height;

  @override
  State<WeightChart> createState() => _WeightChartState();
}

class _WeightChartState extends State<WeightChart> {
  int? _selected;

  void _select(Offset local, double width) {
    final n = widget.entries.length;
    if (n < 2) return;
    final usable = (width - _ChartPainter.leftGutter - 8).clamp(1.0, width);
    final x = (local.dx - _ChartPainter.leftGutter).clamp(0.0, usable);
    final index = (x / usable * (n - 1)).round().clamp(0, n - 1);
    if (index != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = index);
    }
  }

  void _clearSelection() {
    if (_selected != null) setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    final first = entries.first;
    final last = entries.last;
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label:
          'Grafik berat badan, ${entries.length} catatan, dari '
          '${formatKg(first.kg)} kg pada ${formatShortDate(first.date)} '
          'ke ${formatKg(last.kg)} kg pada ${formatShortDate(last.date)}',
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder:
              (context, constraints) => GestureDetector(
                onTapDown:
                    (d) => _select(d.localPosition, constraints.maxWidth),
                onHorizontalDragDown:
                    (d) => _select(d.localPosition, constraints.maxWidth),
                onHorizontalDragUpdate:
                    (d) => _select(d.localPosition, constraints.maxWidth),
                onHorizontalDragEnd: (_) => _clearSelection(),
                onHorizontalDragCancel: _clearSelection,
                child: CustomPaint(
                  size: Size(constraints.maxWidth, widget.height),
                  painter: _ChartPainter(
                    entries: entries,
                    selected: _selected,
                    line: p.matrasTeks,
                    grid: p.garis,
                    surface: p.permukaan,
                    ink: p.tinta,
                    inkMuted: p.tintaPudar,
                    labelStyle: textTheme.labelSmall!,
                  ),
                ),
              ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.entries,
    required this.selected,
    required this.line,
    required this.grid,
    required this.surface,
    required this.ink,
    required this.inkMuted,
    required this.labelStyle,
  });

  /// Ruang label sumbu-y di kiri.
  static const leftGutter = 38.0;
  static const _top = 34.0;
  static const _bottom = 20.0;

  final List<WeightEntry> entries;
  final int? selected;
  final Color line;
  final Color grid;
  final Color surface;
  final Color ink;
  final Color inkMuted;
  final TextStyle labelStyle;

  TextPainter _text(
    String s,
    Color color, {
    bool bold = false,
    double? fontSize,
  }) => TextPainter(
    text: TextSpan(
      text: s,
      style: labelStyle.copyWith(
        color: color,
        fontSize: fontSize ?? labelStyle.fontSize,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  /// Kurva monotone cubic Hermite (halus tanpa overshoot ekstrem).
  Path _buildSpline(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    final n = pts.length;
    if (n == 2) {
      path.lineTo(pts[1].dx, pts[1].dy);
      return path;
    }

    final secants = List<double>.filled(n - 1, 0);
    for (var i = 0; i < n - 1; i++) {
      final dx = pts[i + 1].dx - pts[i].dx;
      secants[i] = dx.abs() < 1e-6 ? 0 : (pts[i + 1].dy - pts[i].dy) / dx;
    }

    final tangents = List<double>.filled(n, 0);
    tangents[0] = secants[0];
    tangents[n - 1] = secants[n - 2];
    for (var i = 1; i < n - 1; i++) {
      if (secants[i - 1] * secants[i] <= 0) {
        tangents[i] = 0;
      } else {
        tangents[i] = (secants[i - 1] + secants[i]) / 2;
      }
    }

    // Clamp Fritsch-Carlson agar monoton & rapi.
    for (var i = 0; i < n - 1; i++) {
      final m = secants[i];
      if (m.abs() < 1e-6) {
        tangents[i] = 0;
        tangents[i + 1] = 0;
      } else {
        final a = tangents[i] / m;
        final b = tangents[i + 1] / m;
        final h = a * a + b * b;
        if (h > 9) {
          final tau = 3 / math.sqrt(h);
          tangents[i] = tau * a * m;
          tangents[i + 1] = tau * b * m;
        }
      }
    }

    for (var i = 0; i < n - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final dx = p1.dx - p0.dx;
      final cp1 = Offset(p0.dx + dx / 3, p0.dy + tangents[i] * dx / 3);
      final cp2 = Offset(p1.dx - dx / 3, p1.dy - tangents[i + 1] * dx / 3);
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p1.dx, p1.dy);
    }

    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final values = entries.map((e) => e.kg);
    var lo = values.reduce(math.min);
    var hi = values.reduce(math.max);
    // Rentang minimal 2 kg supaya perubahan kecil tidak terlihat dramatis.
    final pad = math.max(0.0, 2 - (hi - lo)) / 2 + 0.5;
    lo = (lo - pad).floorToDouble();
    hi = (hi + pad).ceilToDouble();

    final plot = Rect.fromLTRB(
      leftGutter,
      _top,
      size.width - 8,
      size.height - _bottom,
    );
    double xAt(int i) =>
        plot.left +
        plot.width * (entries.length == 1 ? 0 : i / (entries.length - 1));
    double yAt(double kg) => plot.bottom - (kg - lo) / (hi - lo) * plot.height;

    final pts = [
      for (var i = 0; i < entries.length; i++)
        Offset(xAt(i), yAt(entries[i].kg)),
    ];

    // Grid resesif: batas atas & bawah + garis tengah tipis.
    final gridPaint =
        Paint()
          ..color = grid
          ..strokeWidth = 1;
    for (final v in [lo, hi]) {
      final y = yAt(v);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      final t = _text(formatKg(v), inkMuted, fontSize: 11);
      t.paint(canvas, Offset(plot.left - t.width - 6, y - t.height / 2));
    }
    final midY = (plot.top + plot.bottom) / 2;
    canvas.drawLine(
      Offset(plot.left, midY),
      Offset(plot.right, midY),
      Paint()
        ..color = grid.withValues(alpha: 0.55)
        ..strokeWidth = 1,
    );

    // Tanggal pertama & terakhir di bawah sumbu.
    final firstDate = _text(
      formatShortDate(entries.first.date),
      inkMuted,
      fontSize: 11,
    );
    firstDate.paint(canvas, Offset(plot.left, plot.bottom + 5));
    final lastDate = _text(
      formatShortDate(entries.last.date),
      inkMuted,
      fontSize: 11,
    );
    lastDate.paint(
      canvas,
      Offset(plot.right - lastDate.width, plot.bottom + 5),
    );

    // Kurva spline halus + area gradasi lembut ke transparan.
    final spline = _buildSpline(pts);
    final areaPath =
        Path.from(spline)
          ..lineTo(pts.last.dx, plot.bottom)
          ..lineTo(pts.first.dx, plot.bottom)
          ..close();
    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            line.withValues(alpha: 0.22),
            line.withValues(alpha: 0.0),
          ],
        ).createShader(plot),
    );

    canvas.drawPath(
      spline,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // Titik-titik kecil pada data jika jumlah catatan ringkas.
    if (pts.length <= 12) {
      final dotSurface = Paint()..color = surface;
      final dotFill = Paint()..color = line.withValues(alpha: 0.75);
      for (final o in pts) {
        canvas.drawCircle(o, 3.2, dotSurface);
        canvas.drawCircle(o, 2.0, dotFill);
      }
    }

    final last = entries.length - 1;
    final focus = selected ?? last;
    final focusOffset = pts[focus];

    // Garis panduan vertikal halus saat di-scrub.
    if (selected != null) {
      final guidePaint =
          Paint()
            ..color = inkMuted.withValues(alpha: 0.55)
            ..strokeWidth = 1;
      var y = plot.top;
      while (y < plot.bottom) {
        final end = math.min(y + 3.0, plot.bottom);
        canvas.drawLine(
          Offset(focusOffset.dx, y),
          Offset(focusOffset.dx, end),
          guidePaint,
        );
        y += 6.0;
      }
    }

    // Marker titik fokus dengan halo memakai warna surface kartu (p.permukaan).
    canvas.drawCircle(focusOffset, 6.5, Paint()..color = surface);
    canvas.drawCircle(focusOffset, 4.2, Paint()..color = line);

    // Tooltip pill kontras yang selalu aman dari tepi atas & samping.
    final e = entries[focus];
    final labelText =
        selected == null
            ? '${formatKg(e.kg)} kg'
            : '${formatKg(e.kg)} kg · ${formatShortDate(e.date)}';
    final tp = _text(labelText, surface, bold: true, fontSize: 11.5);
    const padH = 8.0;
    const padV = 4.0;
    final pillW = tp.width + padH * 2;
    final pillH = tp.height + padV * 2;
    final pillX =
        (focusOffset.dx - pillW / 2)
            .clamp(plot.left, math.max(plot.left, size.width - pillW - 2))
            .toDouble();
    final pillY =
        (focusOffset.dy - pillH - 10)
            .clamp(2.0, math.max(2.0, plot.bottom - pillH))
            .toDouble();

    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(pillX, pillY, pillW, pillH),
      const Radius.circular(8),
    );
    canvas.drawRRect(pillRect, Paint()..color = ink);
    tp.paint(canvas, Offset(pillX + padH, pillY + padV));
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.entries != entries ||
      old.selected != selected ||
      old.line != line ||
      old.surface != surface ||
      old.ink != ink;
}
