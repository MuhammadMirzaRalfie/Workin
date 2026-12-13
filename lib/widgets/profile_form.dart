import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/exercise.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'level_bars.dart';
import 'workin_ui.dart';

/// Form berat badan, level kebugaran, dan target hari latihan per minggu.
/// Dipakai di onboarding (dengan [WorkinActionBar] eksternal) dan pengaturan.
class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.submitLabel,
    this.onSaved,
    this.showSubmitButton = true,
    this.onSelectionChanged,
  });

  final String submitLabel;
  final VoidCallback? onSaved;

  /// Jika `false`, tombol simpan tidak dirender di dalam form (mis. saat layar
  /// induk memakai [WorkinActionBar] menempel di bawah dan memanggil
  /// `ProfileFormState.submit`).
  final bool showSubmitButton;

  /// Dipanggil saat level atau target mingguan berubah (untuk ringkasan live).
  final void Function(Level level, int targetDays)? onSelectionChanged;

  @override
  State<ProfileForm> createState() => ProfileFormState();
}

class ProfileFormState extends State<ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  final _weightFocus = FocusNode();
  late final TextEditingController _weight;
  late int _targetDays;
  late Level _level;
  bool _weightFocused = false;

  Level get selectedLevel => _level;
  int get selectedTargetDays => _targetDays;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    _level = state.level;
    final w = state.weightKg;
    _weight = TextEditingController(
      text: w == null ? '' : _formatWeight(w),
    );
    _targetDays = state.weeklyTargetDays;
    _weightFocus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_weightFocused != _weightFocus.hasFocus) {
      setState(() => _weightFocused = _weightFocus.hasFocus);
    }
  }

  @override
  void dispose() {
    _weightFocus
      ..removeListener(_onFocusChange)
      ..dispose();
    _weight.dispose();
    super.dispose();
  }

  String _formatWeight(double kg) {
    final rounded = (kg * 10).round() / 10;
    return rounded % 1 == 0
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
  }

  void _adjustWeight(double delta) {
    HapticFeedback.selectionClick();
    final current = double.tryParse(_weight.text.replaceAll(',', '.'));
    final base = current ?? 60.0;
    final next = (base + delta).clamp(25.0, 300.0);
    final formatted = _formatWeight(next);
    _weight.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    _formKey.currentState?.validate();
  }

  void _selectLevel(Level level) {
    if (_level == level) return;
    HapticFeedback.selectionClick();
    setState(() => _level = level);
    widget.onSelectionChanged?.call(_level, _targetDays);
  }

  void _selectTargetDays(int days) {
    if (_targetDays == days) return;
    HapticFeedback.selectionClick();
    setState(() => _targetDays = days);
    widget.onSelectionChanged?.call(_level, _targetDays);
  }

  /// Validasi dan simpan profil ke [AppState].
  Future<void> submit() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.lightImpact();
    final weight = double.parse(_weight.text.replaceAll(',', '.'));
    await AppScope.read(context).saveProfile(
      weightKg: weight,
      weeklyTargetDays: _targetDays,
      level: _level,
    );
    widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Berat badan', style: textTheme.titleMedium),
          const SizedBox(height: 3),
          Text(
            'Dipakai untuk memperkirakan kalori yang terbakar.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          AnimatedContainer(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: p.permukaan,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color:
                    _weightFocused
                        ? p.matrasTeks
                        : p.garis.withValues(alpha: 0.9),
                width: _weightFocused ? 1.8 : 1.0,
              ),
              boxShadow:
                  isLight
                      ? const [
                        BoxShadow(
                          color: Color(0x0A111C17),
                          blurRadius: 14,
                          offset: Offset(0, 4),
                        ),
                      ]
                      : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _WeightStepButton(
                  label: '-1',
                  tooltip: 'Kurangi 1 kg',
                  onTap: () => _adjustWeight(-1),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _weight,
                    focusNode: _weightFocus,
                    textAlign: TextAlign.center,
                    style: numeralStyle(36, color: p.tinta),
                    cursorColor: p.matrasTeks,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: InputDecoration(
                      filled: false,
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      hintText: '65',
                      hintStyle: numeralStyle(
                        36,
                        color: p.tintaPudar.withValues(alpha: 0.35),
                      ),
                      suffixText: 'kg',
                      suffixStyle: numeralStyle(
                        18,
                        color: p.tintaPudar,
                      ).copyWith(fontWeight: FontWeight.w600),
                      errorMaxLines: 2,
                      errorStyle: textTheme.bodySmall?.copyWith(
                        color: p.bahaya,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    validator: (value) {
                      final v = double.tryParse(
                        (value ?? '').replaceAll(',', '.'),
                      );
                      if (v == null) return 'Isi berat badan dulu';
                      if (v < 25 || v > 300) return 'Masukkan angka 25–300 kg';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                _WeightStepButton(
                  label: '+1',
                  tooltip: 'Tambah 1 kg',
                  onTap: () => _adjustWeight(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Level kebugaran', style: textTheme.titleMedium),
          const SizedBox(height: 3),
          Text(
            'Menentukan latihan harian yang disarankan.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < Level.values.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _LevelAthleticCard(
              level: Level.values[i],
              selected: _level == Level.values[i],
              duration: animDuration,
              onTap: () => _selectLevel(Level.values[i]),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Target latihan per minggu',
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.matras.withValues(alpha: isLight ? 0.11 : 0.24),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '$_targetDays hari per minggu',
                  style: textTheme.labelSmall?.copyWith(
                    color: p.matrasTeks,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var d = 1; d <= 7; d++) ...[
                if (d > 1) const SizedBox(width: 6),
                Expanded(
                  child: _TargetDayButton(
                    dayCount: d,
                    selected: _targetDays == d,
                    duration: animDuration,
                    onTap: () => _selectTargetDays(d),
                  ),
                ),
              ],
            ],
          ),
          if (widget.showSubmitButton) ...[
            const SizedBox(height: 28),
            FilledButton(
              onPressed: submit,
              child: Text(widget.submitLabel),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeightStepButton extends StatelessWidget {
  const _WeightStepButton({
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(12);

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: p.permukaanTinggi,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: p.garis.withValues(alpha: 0.8)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Text(
                  label,
                  style: numeralStyle(18, color: p.tinta),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelAthleticCard extends StatelessWidget {
  const _LevelAthleticCard({
    required this.level,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final Level level;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final radius = BorderRadius.circular(AppRadius.md);
    final bg =
        selected
            ? Color.alphaBlend(
              p.matras.withValues(alpha: isLight ? 0.08 : 0.22),
              p.permukaan,
            )
            : p.permukaan;

    return Semantics(
      button: true,
      selected: selected,
      label: '${level.label}, ${level.description}',
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: Border.all(
            color: selected ? p.matras : p.garis.withValues(alpha: 0.85),
            width: selected ? 1.8 : 1.0,
          ),
          boxShadow:
              isLight
                  ? [
                    BoxShadow(
                      color:
                          selected
                              ? p.matras.withValues(alpha: 0.08)
                              : const Color(0x08111C17),
                      blurRadius: selected ? 14 : 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                  : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          selected
                              ? p.matras.withValues(alpha: isLight ? 0.14 : 0.3)
                              : p.permukaanTinggi,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: LevelBars(
                      level: level,
                      height: 18,
                      color: selected ? p.matrasTeks : p.tintaPudar,
                      emptyColor: p.garis,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          level.label,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w700,
                            color: p.tinta,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          level.description,
                          style: textTheme.bodySmall?.copyWith(
                            color: p.tintaPudar,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? p.matras : Colors.transparent,
                      border: Border.all(
                        color: selected ? p.matras : p.garis,
                        width: selected ? 1.5 : 1.5,
                      ),
                    ),
                    child:
                        selected
                            ? Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: p.onMatras,
                            )
                            : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TargetDayButton extends StatelessWidget {
  const _TargetDayButton({
    required this.dayCount,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final int dayCount;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(AppRadius.sm);

    return Semantics(
      button: true,
      selected: selected,
      label: '$dayCount hari',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: selected ? p.matras : p.permukaan,
              borderRadius: radius,
              border: Border.all(
                color: selected ? p.matras : p.garis.withValues(alpha: 0.9),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$dayCount',
                  style: numeralStyle(
                    21,
                    color: selected ? p.onMatras : p.tinta,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: duration,
                  width: selected ? 12 : 4,
                  height: 3,
                  decoration: BoxDecoration(
                    color:
                        selected
                            ? p.kunyit
                            : p.tintaPudar.withValues(alpha: 0.22),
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
