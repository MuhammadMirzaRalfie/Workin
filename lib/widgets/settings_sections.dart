import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/backup.dart';
import '../services/reminders.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';

/// Nyala/mati panduan suara saat latihan.
class VoiceSetting extends StatelessWidget {
  const VoiceSetting({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Panduan suara'),
      subtitle: const Text(
        'Menyebut gerakan, hitung mundur, dan "setengah jalan" saat latihan',
      ),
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
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pengingat latihan'),
          subtitle: Text(
            r.enabled
                ? '$days, pukul ${formatTime(r.hour, r.minute)}'
                : 'Notifikasi kontekstual di hari dan jam pilihanmu',
          ),
          value: r.enabled,
          onChanged: (v) => _toggle(r, v),
        ),
        if (_denied)
          Text(
            'Izin notifikasi ditolak. Aktifkan di pengaturan aplikasi di HP, '
            'lalu coba lagi.',
            style: textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        if (r.enabled) ...[
          const SizedBox(height: 4),
          Text(
            'Otomatis dilewati jika kamu sudah selesai latihan hari itu.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text('Jam latihan', style: textTheme.bodyMedium)),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () => _pickTime(r, isStreak: false),
                child: Text(
                  formatTime(r.hour, r.minute),
                  style: numeralStyle(24, color: p.matrasTeks),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(dayShortNames[d - 1]),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  showCheckmark: false,
                  selected: r.weekdays.contains(d),
                  onSelected: (_) => _toggleDay(r, d),
                ),
            ],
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
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Pengingat jaga streak'),
            subtitle: Text(
              r.streakReminderEnabled
                  ? 'Pukul ${formatTime(r.streakHour, r.streakMinute)} jika jadwal hari ini belum selesai'
                  : 'Pengingat malam opsional di hari jadwal latihan',
            ),
            value: r.streakReminderEnabled,
            onChanged: (v) => _toggleStreak(r, v),
          ),
          if (r.streakReminderEnabled) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text('Jam malam', style: textTheme.bodyMedium),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () => _pickTime(r, isStreak: true),
                  child: Text(
                    formatTime(r.streakHour, r.streakMinute),
                    style: numeralStyle(24, color: p.matrasTeks),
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

/// Bagian Cadangkan & Pulihkan Data (JSON lokal) di lembar Pengaturan.
class BackupSetting extends StatelessWidget {
  const BackupSetting({
    super.key,
    this.sharer = const MethodChannelBackupSharer(),
  });

  final BackupSharer sharer;

  Future<void> _openExportDialog(BuildContext context) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final jsonText = state.exportBackupJson();
    final summary = _summaryLine(
      sessions: state.sessions.length,
      customWorkouts: state.customWorkouts.length,
      weightLogs: state.weightLog.length,
      hasPlan: state.plan != null,
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          title: const Text('Ekspor cadangan JSON'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Cadangan skema v$backupSchemaVersion berisi profil, jadwal, '
                'riwayat sesi, rekor gerakan, latihan buatan, pengingat, dan '
                'catatan berat.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Text(summary, style: textTheme.bodySmall),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: jsonText));
                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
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
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () async {
                  final shared = await sharer.shareJson(
                    jsonContent: jsonText,
                    subject: 'Cadangan Data Workin (${formatShortDate(state.now)})',
                  );
                  if (!dialogContext.mounted) return;
                  if (!shared) {
                    await Clipboard.setData(ClipboardData(text: jsonText));
                    if (!dialogContext.mounted) return;
                    Navigator.of(dialogContext).pop();
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Cadangan JSON disalin ke papan klip'),
                        ),
                      );
                    return;
                  }
                  Navigator.of(dialogContext).pop();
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
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openRestoreDialog(BuildContext context) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final restored = await showDialog<BackupPayload>(
      context: context,
      builder: (_) => _RestoreBackupDialog(state: state),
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
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => _openExportDialog(context),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Ekspor cadangan JSON'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => _openRestoreDialog(context),
          icon: const Icon(Icons.restore_rounded, size: 18),
          label: const Text('Pulihkan cadangan'),
        ),
      ],
    );
  }
}

class _RestoreBackupDialog extends StatefulWidget {
  const _RestoreBackupDialog({required this.state});

  final AppState state;

  @override
  State<_RestoreBackupDialog> createState() => _RestoreBackupDialogState();
}

class _RestoreBackupDialogState extends State<_RestoreBackupDialog> {
  final _controller = TextEditingController();
  String? _errorText;
  bool _restoring = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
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

  Future<void> _submit() async {
    final raw = _controller.text;
    final BackupPayload preview;
    try {
      preview = parseAndValidateBackupJson(raw);
    } on BackupValidationException catch (e) {
      setState(() => _errorText = e.message);
      return;
    }

    setState(() => _errorText = null);

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (confirmContext) => AlertDialog(
            title: const Text('Timpa data saat ini?'),
            content: Text(
              'Pemulihan akan mengganti seluruh data saat ini dengan cadangan '
              'dari ${formatDateTime(preview.exportedAt)} '
              '(${preview.sessionCount} sesi, '
              '${preview.customWorkoutCount} latihan buatan, '
              '${preview.weightLogCount} catatan berat).',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(confirmContext).pop(false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Navigator.of(confirmContext).pop(true),
                child: const Text('Ya, pulihkan'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _restoring = true);
    try {
      final restored = await widget.state.restoreFromBackupJson(raw);
      if (!mounted) return;
      Navigator.of(context).pop(restored);
    } on BackupValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _restoring = false;
        _errorText = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final errorColor = Theme.of(context).colorScheme.error;

    return AlertDialog(
      title: const Text('Pulihkan cadangan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tempel teks JSON hasil ekspor Workin di bawah ini.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 6,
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
              Text(
                _errorText!,
                style: textTheme.bodySmall?.copyWith(color: errorColor),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: _restoring ? null : _pasteFromClipboard,
                icon: const Icon(Icons.content_paste_rounded, size: 18),
                label: const Text('Tempel dari papan klip'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _restoring ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _restoring ? null : _submit,
          child: const Text('Pulihkan cadangan'),
        ),
      ],
    );
  }
}
