import 'package:flutter/material.dart';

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
