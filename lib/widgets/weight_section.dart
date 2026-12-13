import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'metric.dart';
import 'weight_chart.dart';
import 'workin_ui.dart';

/// Berat terbaru, trend pill, grafik mulus, dan bottom sheet pencatatan.
class WeightSection extends StatelessWidget {
  const WeightSection({super.key});

  Future<void> _log(BuildContext context) async {
    final state = AppScope.read(context);
    final kg = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _WeightLogSheet(initialKg: state.weightKg),
    );
    if (kg != null) {
      HapticFeedback.mediumImpact();
      await state.logWeight(kg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final log = AppScope.of(context).weightLog;
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WorkinSectionHeader(
          title: 'Berat badan',
          trailing: TextButton.icon(
            style: TextButton.styleFrom(
              backgroundColor: p.permukaanTinggi,
              foregroundColor: p.matrasTeks,
              minimumSize: const Size(48, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: const StadiumBorder(),
              textStyle: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => _log(context),
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Catat berat'),
          ),
        ),
        const SizedBox(height: 12),
        WorkinCard(
          padding: log.isEmpty ? EdgeInsets.zero : const EdgeInsets.all(16),
          child:
              log.isEmpty
                  ? const WorkinEmptyState(
                    icon: Icons.monitor_weight_outlined,
                    title: 'Belum ada catatan berat',
                    description:
                        'Catat berat badan terbarumu agar perkiraan kalori dan tren berat tetap akurat.',
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  )
                  : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Metric(
                              value: formatKg(log.last.kg),
                              unit: 'kg',
                              label:
                                  'terakhir, ${formatShortDate(log.last.date)}',
                              size: 36,
                            ),
                          ),
                          if (log.length > 1) ...[
                            const SizedBox(width: 12),
                            _WeightTrendBadge(
                              diffKg: log.last.kg - log.first.kg,
                              sinceDate: log.first.date,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (log.length > 1)
                        WeightChart(entries: log)
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: p.permukaanTinggi,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            'Catat berat secara berkala, grafiknya muncul setelah ada 2 '
                            'catatan. Berat terbaru dipakai untuk menghitung kalori.',
                            style: textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
        ),
      ],
    );
  }
}

class _WeightTrendBadge extends StatelessWidget {
  const _WeightTrendBadge({required this.diffKg, required this.sinceDate});

  final double diffKg;
  final DateTime sinceDate;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final rounded = (diffKg * 10).round() / 10;
    final isDown = rounded < 0;
    final isUp = rounded > 0;
    final arrow = isDown ? '↓ ' : (isUp ? '↑ ' : '');
    final accent =
        isDown
            ? p.matrasTeks
            : isUp
            ? p.kunyit
            : p.tintaPudar;
    final bg =
        isDown
            ? p.matras.withValues(alpha: 0.12)
            : isUp
            ? p.kunyit.withValues(alpha: 0.16)
            : p.permukaanTinggi;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            '$arrow${formatKg(rounded.abs())} kg',
            style: textTheme.labelMedium?.copyWith(
              color: isUp ? p.tinta : accent,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'sejak ${formatShortDate(sinceDate)}',
          style: textTheme.bodySmall?.copyWith(color: p.tintaPudar),
        ),
      ],
    );
  }
}

class _WeightLogSheet extends StatefulWidget {
  const _WeightLogSheet({required this.initialKg});

  final double? initialKg;

  @override
  State<_WeightLogSheet> createState() => _WeightLogSheetState();
}

class _WeightLogSheetState extends State<_WeightLogSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialKg == null ? '' : formatKg(widget.initialKg!),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _step(double delta) {
    HapticFeedback.selectionClick();
    final current =
        double.tryParse(_controller.text.replaceAll(',', '.')) ??
        widget.initialKg ??
        60.0;
    final next = ((current + delta) * 10).round() / 10;
    final clamped = next.clamp(25.0, 300.0);
    _controller.text = formatKg(clamped);
    _controller.selection = TextSelection.collapsed(
      offset: _controller.text.length,
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(
      context,
    ).pop(double.parse(_controller.text.replaceAll(',', '.')));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Catat berat hari ini', style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Dipakai untuk menjaga akurasi perkiraan kalori dan tren beratmu.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WeightStepButton(
                    tooltip: 'Kurangi 0,1 kg',
                    label: '-0,1',
                    onPressed: () => _step(-0.1),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _controller,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      style: numeralStyle(34, color: p.tinta),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      decoration: InputDecoration(
                        suffixText: 'kg',
                        suffixStyle: textTheme.titleMedium?.copyWith(
                          color: p.tintaPudar,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                      validator: (value) {
                        final v = double.tryParse(
                          (value ?? '').replaceAll(',', '.'),
                        );
                        if (v == null) return 'Isi berat badan dulu';
                        if (v < 25 || v > 300) {
                          return 'Masukkan angka 25–300 kg';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) => _submit(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _WeightStepButton(
                    tooltip: 'Tambah 0,1 kg',
                    label: '+0,1',
                    onPressed: () => _step(0.1),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _submit,
                child: const Text('Simpan'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeightStepButton extends StatelessWidget {
  const _WeightStepButton({
    required this.tooltip,
    required this.label,
    required this.onPressed,
  });

  final String tooltip;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.permukaanTinggi,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: SizedBox(
            width: 56,
            height: 60,
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: p.tinta,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
