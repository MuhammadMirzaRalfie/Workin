import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/profile_form.dart';
import '../widgets/settings_sections.dart';
import '../widgets/workin_ui.dart';

/// Halaman Pengaturan penuh (terpisah dari lembar bawah Progres).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          // 1. Tampilan
          Text('TAMPILAN', style: kickerStyle(context)),
          const SizedBox(height: 8),
          WorkinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Tampilan', style: textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Mode gelap lebih nyaman untuk latihan malam di ruangan redup.',
                  style: textTheme.bodySmall?.copyWith(color: p.tintaPudar),
                ),
                const SizedBox(height: 14),
                WorkinPillSwitcher<ThemeMode>(
                  options: const [
                    WorkinPillOption(
                      value: ThemeMode.system,
                      label: 'Ikuti sistem',
                    ),
                    WorkinPillOption(
                      value: ThemeMode.light,
                      label: 'Terang',
                      icon: Icons.light_mode_rounded,
                    ),
                    WorkinPillOption(
                      value: ThemeMode.dark,
                      label: 'Gelap',
                      icon: Icons.dark_mode_rounded,
                    ),
                  ],
                  selected: state.themeMode,
                  onSelected: state.setThemeMode,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 2. Panduan & Pengingat
          Text('PANDUAN & PENGINGAT', style: kickerStyle(context)),
          const SizedBox(height: 8),
          const WorkinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VoiceSetting(),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(),
                ),
                ReminderSetting(),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 3. Cadangkan & Pulihkan Data
          Text('DATA LOKAL', style: kickerStyle(context)),
          const SizedBox(height: 8),
          const WorkinCard(child: BackupSetting()),
          const SizedBox(height: 24),

          // 4. Profil Latihan
          Text('PROFIL LATIHAN', style: kickerStyle(context)),
          const SizedBox(height: 8),
          WorkinCard(
            child: ProfileForm(
              submitLabel: 'Simpan',
              onSaved: () {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('Profil latihan diperbarui')),
                  );
                Navigator.of(context).pop();
              },
            ),
          ),
        ],
      ),
    );
  }
}
