import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/exercise.dart';
import '../theme.dart';
import '../utils/format.dart';

/// Kartu permukaan standar Workin: border hairline halus + bayangan ambient
/// ringan di mode terang, serta dukungan ketuk dengan ripple rapi.
class WorkinCard extends StatelessWidget {
  const WorkinCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.radius = AppRadius.md,
    this.onTap,
    this.onLongPress,
    this.gradient,
    this.showShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Gradient? gradient;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final borderRadius = BorderRadius.circular(radius);
    final resolvedBorder =
        borderColor ??
        (gradient != null
            ? Colors.transparent
            : p.garis.withValues(alpha: 0.85));

    final decoration = BoxDecoration(
      color: gradient == null ? (color ?? p.permukaan) : null,
      gradient: gradient,
      borderRadius: borderRadius,
      border:
          resolvedBorder == Colors.transparent
              ? null
              : Border.all(color: resolvedBorder),
      boxShadow:
          showShadow && isLight
              ? const [
                BoxShadow(
                  color: Color(0x0A111C17),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ]
              : null,
    );

    final content = Padding(padding: padding, child: child);

    if (onTap == null && onLongPress == null) {
      return DecoratedBox(decoration: decoration, child: content);
    }

    return DecoratedBox(
      decoration: decoration,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          onLongPress: onLongPress,
          child: content,
        ),
      ),
    );
  }
}

/// Satu opsi di dalam [WorkinPillSwitcher].
class WorkinPillOption<T> {
  const WorkinPillOption({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Pengganti `SegmentedButton` bergaya atletis dengan track `permukaanTinggi`,
/// thumb aktif bersih, animasi halus, dan haptic `selectionClick`.
class WorkinPillSwitcher<T> extends StatelessWidget {
  const WorkinPillSwitcher({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.compact = false,
    this.expand,
  });

  final List<WorkinPillOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool compact;

  /// Jika null, penuh (`true`) saat normal dan merapat (`false`) saat [compact].
  final bool? expand;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isExpanded = expand ?? !compact;
    final outerRadius = compact ? AppRadius.sm : 12.0;
    final innerRadius = outerRadius - 2;
    final height = compact ? 36.0 : 44.0;
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);

    Widget buildSegment(WorkinPillOption<T> option) {
      final isSelected = option.value == selected;
      final labelColor = isSelected ? p.tinta : p.tintaPudar;

      final labelWidget = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (option.icon != null) ...[
            Icon(option.icon, size: compact ? 14 : 16, color: labelColor),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                option.label,
                maxLines: 1,
                softWrap: false,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: compact ? 12 : 13,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: labelColor,
                ),
              ),
            ),
          ),
        ],
      );

      final pill = Semantics(
        button: true,
        selected: isSelected,
        label: option.label,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(innerRadius),
            onTap: () {
              if (!isSelected) {
                HapticFeedback.selectionClick();
                onSelected(option.value);
              }
            },
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              height: height,
              padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? p.permukaan : Colors.transparent,
                borderRadius: BorderRadius.circular(innerRadius),
                border:
                    isSelected
                        ? Border.all(
                          color: p.garis.withValues(alpha: isLight ? 0.75 : 0.9),
                        )
                        : null,
                boxShadow:
                    isSelected && isLight
                        ? const [
                          BoxShadow(
                            color: Color(0x0D111C17),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ]
                        : null,
              ),
              child: labelWidget,
            ),
          ),
        ),
      );

      return isExpanded ? Expanded(child: pill) : pill;
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.permukaanTinggi,
        borderRadius: BorderRadius.circular(outerRadius),
      ),
      child: Row(
        mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
        children: [for (final option in options) buildSegment(option)],
      ),
    );
  }
}

/// Cincin progres melingkar animasi halus dengan ujung rounded dan [child] tengah.
class WorkinProgressRing extends StatelessWidget {
  const WorkinProgressRing({
    super.key,
    required this.progress,
    this.size = 48,
    this.strokeWidth = 5,
    this.color,
    this.trackColor,
    this.duration = const Duration(milliseconds: 520),
    this.child,
    this.semanticLabel,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final Duration duration;
  final Widget? child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final clamped = progress.clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final fg = color ?? p.matrasTeks;
    final bg = trackColor ?? p.garis;

    final ring = SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: clamped),
        duration: reduceMotion ? Duration.zero : duration,
        curve: Curves.easeOutCubic,
        builder:
            (context, value, _) => CustomPaint(
              painter: _ProgressRingPainter(
                progress: value,
                strokeWidth: strokeWidth,
                color: fg,
                trackColor: bg,
              ),
              child: Center(child: child),
            ),
      ),
    );

    if (semanticLabel == null) return ring;
    return Semantics(label: semanticLabel, child: ring);
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint =
        Paint()
          ..color = trackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final arcPaint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round;

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_ProgressRingPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.color != color ||
      old.trackColor != trackColor;
}

/// Header seksi dengan judul kiri, opsional subjudul, dan kontrol/aksi kanan.
class WorkinSectionHeader extends StatelessWidget {
  const WorkinSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: textTheme.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: textTheme.bodySmall?.copyWith(color: p.tintaPudar),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Barisan 7 tombol hari (`Sen`–`Min`, nilai 1–7) sejajar 1 baris dengan
/// target sentuh nyaman (tinggi ≥48dp), animasi halus, dan haptic.
class WorkinWeekdayPicker extends StatelessWidget {
  const WorkinWeekdayPicker({
    super.key,
    required this.selectedDays,
    required this.onToggleDay,
    this.enabled = true,
    this.activeColor,
    this.activeForeground,
  });

  /// Hari terpilih (1 = Senin .. 7 = Minggu).
  final Set<int> selectedDays;
  final ValueChanged<int> onToggleDay;
  final bool enabled;
  final Color? activeColor;
  final Color? activeForeground;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    final selectedBg = activeColor ?? p.matras;
    final selectedFg = activeForeground ?? p.onMatras;

    return Row(
      children: [
        for (var i = 0; i < dayShortNames.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: _WeekdayButton(
              day: i + 1,
              label: dayShortNames[i],
              selected: selectedDays.contains(i + 1),
              enabled: enabled,
              duration: duration,
              selectedBg: selectedBg,
              selectedFg: selectedFg,
              onTap: () {
                HapticFeedback.selectionClick();
                onToggleDay(i + 1);
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _WeekdayButton extends StatelessWidget {
  const _WeekdayButton({
    required this.day,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.duration,
    required this.selectedBg,
    required this.selectedFg,
    required this.onTap,
  });

  final int day;
  final String label;
  final bool selected;
  final bool enabled;
  final Duration duration;
  final Color selectedBg;
  final Color selectedFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(AppRadius.sm);

    final bg =
        selected
            ? (enabled ? selectedBg : selectedBg.withValues(alpha: 0.45))
            : p.permukaanTinggi;
    final fg =
        selected
            ? selectedFg
            : (enabled ? p.tinta : p.tintaPudar.withValues(alpha: 0.6));

    return Semantics(
      button: true,
      toggled: selected,
      enabled: enabled,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: radius,
              border: Border.all(
                color:
                    selected
                        ? Colors.transparent
                        : p.garis.withValues(alpha: 0.9),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: duration,
                  width: selected ? 10 : 4,
                  height: 3,
                  decoration: BoxDecoration(
                    color:
                        selected
                            ? p.kunyit
                            : p.tintaPudar.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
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

/// Emblem geometris Workin: matras squircle + monogram atletis W + aksen kunyit.
class WorkinBrandMark extends StatelessWidget {
  const WorkinBrandMark({
    super.key,
    this.size = 40,
    this.showWordmark = false,
  });

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    final emblem = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(
          matras: p.matras,
          matrasDeep: p.matrasDeep,
          monogram: p.onMatras,
          accent: p.kunyit,
        ),
      ),
    );

    if (!showWordmark) {
      return Semantics(image: true, label: 'Workin', child: emblem);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        emblem,
        SizedBox(width: size * 0.26),
        Text(
          'Workin',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: (size * 0.56).clamp(18.0, 28.0),
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({
    required this.matras,
    required this.matrasDeep,
    required this.monogram,
    required this.accent,
  });

  final Color matras;
  final Color matrasDeep;
  final Color monogram;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.width * 0.28),
    );

    final bgPaint =
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [matras, matrasDeep],
          ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    // Monogram geometris W bergaya atletis.
    final w = size.width;
    final h = size.height;
    final stroke = w * 0.115;
    final wPaint =
        Paint()
          ..color = monogram
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

    final path =
        Path()
          ..moveTo(w * 0.22, h * 0.30)
          ..lineTo(w * 0.34, h * 0.70)
          ..lineTo(w * 0.50, h * 0.43)
          ..lineTo(w * 0.66, h * 0.70)
          ..lineTo(w * 0.78, h * 0.30);
    canvas.drawPath(path, wPaint);

    // Aksen kunyit di puncak kanan atas sebagai penanda energi.
    canvas.drawCircle(
      Offset(w * 0.78, h * 0.24),
      w * 0.068,
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(_BrandMarkPainter old) =>
      old.matras != matras ||
      old.matrasDeep != matrasDeep ||
      old.monogram != monogram ||
      old.accent != accent;
}

/// Badge kategori dengan tint warna fokus, dot warna, dan label kontras tinggi.
class WorkinCategoryPill extends StatelessWidget {
  const WorkinCategoryPill({
    super.key,
    required this.label,
    required this.color,
    this.compact = false,
    this.onDark = false,
  });

  factory WorkinCategoryPill.focus(
    BodyFocus focus, {
    Key? key,
    required AppPalette palette,
    bool compact = false,
    bool onDark = false,
  }) => WorkinCategoryPill(
    key: key,
    label: focus.label,
    color: palette.focusColor(focus),
    compact: compact,
    onDark: onDark,
  );

  final String label;
  final Color color;
  final bool compact;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bg =
        onDark
            ? Colors.white.withValues(alpha: 0.14)
            : color.withValues(alpha: 0.14);
    final border =
        onDark
            ? Colors.white.withValues(alpha: 0.18)
            : color.withValues(alpha: 0.24);
    final textColor = onDark ? p.onMatras : color;
    final dotColor = onDark ? p.kunyit : color;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 6 : 7,
            height: compact ? 6 : 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          SizedBox(width: compact ? 5 : 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w700,
                color: textColor,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom action bar menempel di bawah dengan permukaan bersih, top hairline,
/// `SafeArea`, dan opsional ringkasan di atas CTA utama.
class WorkinActionBar extends StatelessWidget {
  const WorkinActionBar({
    super.key,
    required this.child,
    this.summary,
    this.summaryText,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 12),
  });

  final Widget child;
  final Widget? summary;
  final String? summaryText;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.permukaan,
        border: Border(top: BorderSide(color: p.garis)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (summary != null) ...[
                summary!,
                const SizedBox(height: 10),
              ] else if (summaryText != null) ...[
                Text(
                  summaryText!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.tintaPudar,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Keadaan kosong yang tenang: ikon dalam lingkaran `permukaanTinggi`, judul,
/// deskripsi ringkas, dan opsional 1 tombol aksi.
class WorkinEmptyState extends StatelessWidget {
  const WorkinEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
  });

  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: padding,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: p.permukaanTinggi,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 26, color: p.matrasTeks),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                ),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
