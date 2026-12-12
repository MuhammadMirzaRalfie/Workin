# 05 — Fase 5: Progress Tracker Hybrid, Backup JSON & Polish Rilis

Status: ready-for-agent
Category: enhancement
Blocked by: 03, 04
Estimate: 2–3 hari kerja

## Ruang Lingkup
- Upgrade `stats.dart` & `progress_screen.dart`:
  - Kartu **Streak** (*current streak* & *best streak*).
  - **Keseimbangan Kategori Otot** (distribusi Push/Pull/Lower/Core/HIIT/Mobilitas dalam 7/30 hari terakhir).
  - Toggle **Tren Mingguan / Bulanan** (sesi, menit, kalori).
  - Bagian **Rekor Terbaik (PR) & Tangga Progresi** gerakan utama.
- Buat fitur **Backup & Restore JSON lokal** (`lib/services/backup.dart`) di Pengaturan: ekspor seluruh `AppState` ke JSON tervalidasi versi skema, impor dengan konfirmasi & validasi aman.
- **Polish Identitas Aplikasi Android:**
  - Ubah `android:label` launcher dari `home_workout` menjadi **Workin**.
  - Pasang ikon aplikasi Workin (adaptive icon Android).
- **Verifikasi End-to-End & Build HP:**
  - `flutter analyze`, seluruh unit & widget test lolos.
  - `flutter build apk` & uji langsung di HP Android (TTS, izin notifikasi Android 13+, Smart Skip, ekspor kalender, backup/restore).

## Kriteria Selesai
- Semua metrik Progress Tracker Hybrid tampil akurat dengan tes unit lengkap.
- Backup → Reset → Restore JSON memulihkan seluruh data tanpa kehilangan entri.
- APK rilis/debug lolos build dan lulus checklist uji di HP Android.
