import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/backup.dart';
import '../services/reminders.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'workin_ui.dart';

/// Baris pengaturan toggle bergaya atletis tanpa SwitchListTile generik.
class _SettingToggleRow extends StatelessWidget {
  const _SettingToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color:
                    value
                        ? p.matras.withValues(alpha: 0.14)
                        : p.permukaanTinggi,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 20,
                color: value ? p.matrasTeks : p.tintaPudar,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: value,
              onChanged: (next) {
                HapticFeedback.selectionClick();
                onChanged(next);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Nyala/mati panduan suara saat latihan.
class VoiceSetting extends StatelessWidget {
  const VoiceSetting({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return _SettingToggleRow(
      icon:
          state.voiceEnabled
              ? Icons.volume_up_rounded
              : Icons.volume_off_rounded,
      title: 'Panduan suara',
      subtitle:
          'Menyebut gerakan, hitung mundur, dan "setengah jalan" saat latihan',
      value: state.voiceEnabled,
      onChanged: state.setVoiceEnabled,
    );
  }
}

/// Pengingat latihan pintar: jadwal kontekstual, Smart Skip, & pengingat streak.
class ReminderSetting extends StatefulWidget {
  const ReminderSetting({super.key});

  @override
  State<ReminderSetting> createState() => _ReminderSettingState();
}

class _ReminderSettingState extends State<ReminderSetting> {
  bool _denied = false;

  Future<void> _toggle(ReminderSettings current, bool enabled) async {
    final state = AppScope.read(context);
    if (enabled && !await state.reminders.requestPermission()) {
      setState(() => _denied = true);
      return;
    }
    setState(() => _denied = false);
    await state.setReminder(current.copyWith(enabled: enabled));
  }

  Future<void> _pickTime(
    ReminderSettings current, {
    required bool isStreak,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: isStreak ? current.streakHour : current.hour,
        minute: isStreak ? current.streakMinute : current.minute,
      ),
      helpText: isStreak ? 'Jam pengingat streak' : 'Jam pengingat',
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
    );
    if (picked == null || !mounted) return;
    final next =
        isStreak
            ? current.copyWith(
              streakHour: picked.hour,
              streakMinute: picked.minute,
            )
            : current.copyWith(hour: picked.hour, minute: picked.minute);
    await AppScope.read(context).setReminder(next);
  }

  void _toggleDay(ReminderSettings current, int day) {
    final days = {...current.weekdays};
    if (!days.remove(day)) days.add(day);
    if (days.isEmpty) return; // minimal satu hari
    AppScope.read(context).setReminder(current.copyWith(weekdays: days));
  }

  Future<void> _toggleStreak(ReminderSettings current, bool enabled) async {
    await AppScope.read(
      context,
    ).setReminder(current.copyWith(streakReminderEnabled: enabled));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = state.reminder;
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final days = [
      for (var d = 1; d <= 7; d++)
        if (r.weekdays.contains(d)) dayShortNames[d - 1],
    ].join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingToggleRow(
          icon: Icons.notifications_active_rounded,
          title: 'Pengingat latihan',
          subtitle:
              r.enabled
                  ? '$days, pukul ${formatTime(r.hour, r.minute)}'
                  : 'Notifikasi kontekstual di hari dan jam pilihanmu',
          value: r.enabled,
          onChanged: (v) => _toggle(r, v),
        ),
        if (_denied) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.bahaya.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              'Izin notifikasi ditolak. Aktifkan di pengaturan aplikasi di HP, '
              'lalu coba lagi.',
              style: textTheme.bodySmall?.copyWith(color: p.bahaya),
            ),
          ),
        ],
        if (r.enabled) ...[
          const SizedBox(height: 8),
          Text(
            'Otomatis dilewati jika kamu sudah selesai latihan hari itu.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jam latihan',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: p.permukaanTinggi,
                  minimumSize: const Size(64, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
                onPressed: () => _pickTime(r, isStreak: false),
                child: Text(
                  formatTime(r.hour, r.minute),
                  style: numeralStyle(22, color: p.matrasTeks),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          WorkinWeekdayPicker(
            selectedDays: r.weekdays,
            onToggleDay: (d) => _toggleDay(r, d),
          ),
          if (state.plan != null) ...[
            const SizedBox(height: 8),
            Text(
              'Saat program 4 minggu aktif, pengingat mengikuti hari jadwal splitmu.',
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 10),
          _SettingToggleRow(
            icon: Icons.local_fire_department_rounded,
            title: 'Pengingat jaga streak',
            subtitle:
                r.streakReminderEnabled
                    ? 'Pukul ${formatTime(r.streakHour, r.streakMinute)} jika jadwal hari ini belum selesai'
                    : 'Pengingat malam opsional di hari jadwal latihan',
            value: r.streakReminderEnabled,
            onChanged: (v) => _toggleStreak(r, v),
          ),
          if (r.streakReminderEnabled) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Jam malam',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: p.permukaanTinggi,
                    minimumSize: const Size(64, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                  onPressed: () => _pickTime(r, isStreak: true),
                  child: Text(
                    formatTime(r.streakHour, r.streakMinute),
                    style: numeralStyle(22, color: p.matrasTeks),
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

/// Bagian Cadangkan & Pulihkan Data (JSON lokal) di halaman Pengaturan.
class BackupSetting extends StatelessWidget {
  const BackupSetting({
    super.key,
    this.sharer = const MethodChannelBackupSharer(),
  });

  final BackupSharer sharer;

  Future<void> _openExportSheet(BuildContext context) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final jsonText = state.exportBackupJson();
    final summary = _summaryLine(
      sessions: state.sessions.length,
      customWorkouts: state.customWorkouts.length,
      weightLogs: state.weightLog.length,
      hasPlan: state.plan != null,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final p = sheetContext.palette;
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Ekspor cadangan JSON', style: textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'Cadangan skema v$backupSchemaVersion berisi profil, jadwal, '
                  'riwayat sesi, rekor gerakan, latihan buatan, pengingat, dan '
                  'catatan berat.',
                  style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
                ),
                const SizedBox(height: 14),
                WorkinCard(
                  padding: const EdgeInsets.all(14),
                  color: p.permukaanTinggi,
                  borderColor: Colors.transparent,
                  showShadow: false,
                  child: Row(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 18,
                        color: p.matrasTeks,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          summary,
                          style: textTheme.bodySmall?.copyWith(
                            color: p.tinta,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: jsonText));
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Cadangan JSON disalin ke papan klip'),
                        ),
                      );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Salin ke papan klip'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final shared = await sharer.shareJson(
                      jsonContent: jsonText,
                      subject:
                          'Cadangan Data Workin (${formatShortDate(state.now)})',
                    );
                    if (!sheetContext.mounted) return;
                    if (!shared) {
                      await Clipboard.setData(ClipboardData(text: jsonText));
                      if (!sheetContext.mounted) return;
                      Navigator.of(sheetContext).pop();
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('Cadangan JSON disalin ke papan klip'),
                          ),
                        );
                      return;
                    }
                    Navigator.of(sheetContext).pop();
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Membuka dialog berbagi cadangan JSON'),
                        ),
                      );
                  },
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: const Text('Bagikan teks JSON'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openRestoreSheet(BuildContext context) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final restored = await showModalBottomSheet<BackupPayload>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RestoreBackupSheet(state: state),
    );
    if (restored == null || !context.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Data berhasil dipulihkan (${restored.sessionCount} sesi, '
            '${restored.customWorkoutCount} latihan buatan)',
          ),
        ),
      );
  }

  static String _summaryLine({
    required int sessions,
    required int customWorkouts,
    required int weightLogs,
    required bool hasPlan,
  }) {
    final parts = <String>[
      '$sessions sesi',
      '$customWorkouts latihan buatan',
      '$weightLogs catatan berat',
      if (hasPlan) 'rencana 4 minggu aktif',
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Cadangkan & pulihkan data', style: textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Simpan seluruh data lokal sebagai JSON atau pulihkan dari cadangan sebelumnya.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => _openExportSheet(context),
          icon: Icon(
            Icons.download_rounded,
            size: 18,
            color: p.matrasTeks,
          ),
          label: const Text('Ekspor cadangan JSON'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => _openRestoreSheet(context),
          icon: Icon(
            Icons.restore_rounded,
            size: 18,
            color: p.matrasTeks,
          ),
          label: const Text('Pulihkan cadangan'),
        ),
      ],
    );
  }
}

/// Bottom sheet pemulihan 2 langkah (input -> preview ringkas) tanpa dialog-di-atas-dialog.
class _RestoreBackupSheet extends StatefulWidget {
  const _RestoreBackupSheet({required this.state});

  final AppState state;

  @override
  State<_RestoreBackupSheet> createState() => _RestoreBackupSheetState();
}

class _RestoreBackupSheetState extends State<_RestoreBackupSheet> {
  final _controller = TextEditingController();
  String? _errorText;
  BackupPayload? _preview;
  bool _restoring = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    HapticFeedback.selectionClick();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text;
    if (text == null || text.trim().isEmpty) {
      setState(() => _errorText = 'Papan klip kosong.');
      return;
    }
    setState(() {
      _controller.text = text;
      _errorText = null;
    });
  }

  void _validateAndPreview() {
    final raw = _controller.text;
    try {
      final parsed = parseAndValidateBackupJson(raw);
      HapticFeedback.selectionClick();
      setState(() {
        _errorText = null;
        _preview = parsed;
      });
    } on BackupValidationException catch (e) {
      setState(() => _errorText = e.message);
    }
  }

  Future<void> _confirmRestore() async {
    final raw = _controller.text;
    setState(() => _restoring = true);
    try {
      final restored = await widget.state.restoreFromBackupJson(raw);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(restored);
    } on BackupValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _restoring = false;
        _preview = null;
        _errorText = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final preview = _preview;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + bottomInset),
        child:
            preview == null
                ? _buildInputStep(p, textTheme)
                : _buildPreviewStep(p, textTheme, preview),
      ),
    );
  }

  Widget _buildInputStep(AppPalette p, TextTheme textTheme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pulihkan cadangan', style: textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Tempel teks JSON hasil ekspor Workin di bawah ini untuk melihat ringkasan sebelum dipulihkan.',
          style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _controller,
          maxLines: 5,
          minLines: 4,
          onChanged: (_) {
            if (_errorText != null) setState(() => _errorText = null);
          },
          decoration: const InputDecoration(
            hintText: '{"app":"Workin","schemaVersion":3,...}',
            alignLabelWithHint: true,
          ),
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: p.bahaya.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              _errorText!,
              style: textTheme.bodySmall?.copyWith(color: p.bahaya),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              backgroundColor: p.permukaanTinggi,
              foregroundColor: p.tinta,
              minimumSize: const Size(48, 42),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: const StadiumBorder(),
            ),
            onPressed: _restoring ? null : _pasteFromClipboard,
            icon: Icon(
              Icons.content_paste_rounded,
              size: 16,
              color: p.matrasTeks,
            ),
            label: const Text('Tempel dari papan klip'),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _restoring ? null : _validateAndPreview,
          child: const Text('Pulihkan cadangan'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _restoring ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
      ],
    );
  }

  Widget _buildPreviewStep(
    AppPalette p,
    TextTheme textTheme,
    BackupPayload preview,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.kunyit.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.restore_rounded, color: p.kunyit, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Timpa data saat ini?', style: textTheme.titleLarge),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Seluruh data di perangkat ini akan diganti dengan isi cadangan berikut:',
          style: textTheme.bodyMedium?.copyWith(color: p.tintaPudar),
        ),
        const SizedBox(height: 14),
        WorkinCard(
          showShadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PreviewMetaRow(
                label: 'Waktu ekspor',
                value: formatDateTime(preview.exportedAt),
              ),
              const SizedBox(height: 8),
              const Divider(),
              const SizedBox(height: 8),
              _PreviewMetaRow(
                label: 'Riwayat sesi',
                value: '${preview.sessionCount} sesi',
              ),
              const SizedBox(height: 6),
              _PreviewMetaRow(
                label: 'Latihan buatan',
                value: '${preview.customWorkoutCount} program',
              ),
              const SizedBox(height: 6),
              _PreviewMetaRow(
                label: 'Catatan berat',
                value: '${preview.weightLogCount} catatan',
              ),
              if (preview.plan != null) ...[
                const SizedBox(height: 6),
                _PreviewMetaRow(
                  label: 'Rencana aktif',
                  value: preview.plan!.splitStyle.label,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: p.bahaya,
            foregroundColor: Colors.white,
          ),
          onPressed: _restoring ? null : _confirmRestore,
          child: const Text('Ya, pulihkan'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed:
              _restoring ? null : () => setState(() => _preview = null),
          child: const Text('Kembali'),
        ),
      ],
    );
  }
}

class _PreviewMetaRow extends StatelessWidget {
  const _PreviewMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(color: p.tintaPudar),
          ),
        ),
        Text(
          value,
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
