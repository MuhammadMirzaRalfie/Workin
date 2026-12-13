# Progres Pengerjaan

Rancangan lengkap: [RANCANGAN.md](RANCANGAN.md). Perbarui file ini setiap
selesai satu sesi kerja.

**Status:** `[x]` selesai, `[~]` sebagian / perlu dicek, `[ ]` belum.

## Ringkasan terakhir

**13 Des 2026**: Seluruh implementasi kode **Workin v3 (Fase 1–5)** selesai!
Semua fitur terkunci telah dibangun dan diverifikasi: pustaka 8 kategori
fungsional + tangga progresi & figur animasi, mesin split & jadwal Sen–Min
fleksibel, pemutar pintar (ganti variasi cepat, Tabata/EMOM, Kiri/Kanan
otomatis, catatan `+/-` & deteksi PR), navigasi 4 tab + kalender in-app + ekspor
kalender HP (Intent & `.ics`), notifikasi kontekstual + Smart Skip + pengingat
jaga streak, progress tracker hybrid (streak, tren mingguan/bulanan,
keseimbangan otot 7/30 hari, PR & tangga progresi), backup/restore JSON lokal
tervalidasi, serta identitas & adaptive icon Android **Workin**.

Status verifikasi akhir v3 (pasca perombakan UI anti-slop `ui-ux-pro-max`):
- `flutter analyze`: **0 issues**
- `flutter test`: **130 tes lolos (100%)**
- `flutter build apk --release`: **berhasil**
  (`build/app/outputs/flutter-apk/app-release.apk`, **22,9 MB**)
- Sistem desain induk (`design-system/workin/MASTER.md`): hierarki permukaan
  3-tingkat (*Studio Mineral* & *Obsidian Forest*), `workin_ui.dart`, custom
  `WorkinBottomDock`, perbaikan 4 bug visual/kontras, verifikasi visual seluruh
  layar mode terang & gelap.

Repo: https://github.com/MuhammadMirzaRalfie/Workin (branch `main`).

Langkah berikutnya: pasang `app-release.apk` di HP Android fisik untuk
menyelesaikan checklist uji perangkat di bawah.

---

## Versi 1

- [x] Onboarding: berat, level, target hari/minggu
- [x] Beranda: latihan hari ini, ringkasan, grafik mingguan
- [x] Pustaka 19 program berbasis riset (seluruh tubuh + 5 bagian tubuh × 3 level)
- [x] Pemutar latihan: waktu & repetisi, istirahat, pemanasan/pendinginan
- [x] Layar tetap menyala saat latihan (`wakelock_plus`)
- [x] Redesign "resep gerak" + font + mode gelap
- [x] Figur animasi untuk semua gerakan
- [x] Riwayat sesi (hapus dengan geser)

## Versi 2

| # | Fitur | Status | Catatan |
|---|---|---|---|
| F1 | Panduan suara | [~] | Logika & UI selesai dan dites. Suara asli TTS belum didengar di HP |
| F2 | Penilaian + saran level | [x] | Ringkasan latihan, kartu saran di beranda |
| F3 | Program 4 minggu | [x] | Ditingkatkan menjadi mesin split fleksibel Sen–Min di v3 |
| F4 | Latihan buatan sendiri | [x] | Tab Latihan → "Latihanku" → Buat latihan |
| F5 | Pengingat latihan | [~] | Ditingkatkan ke notifikasi kontekstual + Smart Skip + streak di v3 |
| F7 | Catatan berat badan | [x] | Tab Progres → "Berat badan", grafik garis |

---

## Versi 3 (Implementasi 5 Fase — Selesai)

Spec induk: GitHub Issue **#1** (`.scratch/workin-v3/spec.md`) | Blueprint: [BLUEPRINT.pdf](BLUEPRINT.pdf).

| Fase | Fokus | Status | Issue GitHub |
|---|---|---|---|
| Fase 1 | 8 kategori fungsional, gerakan Pull/Core/HIIT/Mobilitas, tangga progresi, figur animasi, migrasi data | [x] | [#3](https://github.com/MuhammadMirzaRalfie/Workin/issues/3) |
| Fase 2 | Mesin split & jadwal hari (Sen–Min), opsi mobilitas hari istirahat, catch-up, update Beranda & Latihan | [x] | [#4](https://github.com/MuhammadMirzaRalfie/Workin/issues/4) |
| Fase 3 | Pemutar pintar: ganti variasi cepat, HIIT Tabata/EMOM, Kiri/Kanan otomatis, tombol +/- & pencatatan PR | [x] | [#5](https://github.com/MuhammadMirzaRalfie/Workin/issues/5) |
| Fase 4 | Navigasi 4 tab, tab Kalender in-app, ekspor/sinkron Kalender HP, notifikasi kontekstual + Smart Skip + streak | [x] | [#6](https://github.com/MuhammadMirzaRalfie/Workin/issues/6) |
| Fase 5 | Progress tracker hybrid (streak, keseimbangan otot, tren bulanan, PR), backup/restore JSON, ikon & nama Workin, verifikasi rilis | [x] | [#7](https://github.com/MuhammadMirzaRalfie/Workin/issues/7) |

### Checklist verifikasi di HP Android fisik

- [x] Build Android release lolos (`build/app/outputs/flutter-apk/app-release.apk`, 22,8 MB). Paket terkunci: `flutter_tts` 4.2.3, `flutter_local_notifications` 19.5.0, `timezone` 0.10.1, `wakelock_plus` 1.2.10; desugaring aktif.
- [ ] Ikon launcher **Workin** (matras hijau + monogram W putih + aksen kunyit) dan label aplikasi **Workin** tampil rapi di home screen & app drawer.
- [ ] Suara TTS bahasa Indonesia terdengar dan tidak terpotong (termasuk aba-aba Kiri/Kanan & HIIT). Jika HP belum punya suara Indonesia, unduh di Setelan → Bahasa → Text-to-speech.
- [ ] Izin notifikasi muncul saat pengingat dinyalakan (Android 13+) dan ikon notifikasi tampil.
- [ ] Notifikasi kontekstual muncul di jam pilihan, serta **Smart Skip** membatalkan pengingat hari itu setelah menyelesaikan 1 sesi latihan.
- [ ] Ekspor ke Kalender HP (Android Calendar Intent & berbagi `.ics`) berjalan mulus.
- [ ] Siklus **Ekspor JSON → Salin/Bagikan → Pulihkan cadangan** berjalan lancar di Pengaturan.
- [ ] Geser urutan gerakan di editor latihan buatan (tahan lalu geser) berjalan mulus.

### Batasan yang diketahui

- Jadwal pengingat bisa meleset beberapa menit (mode tidak-eksak, tanpa izin
  alarm presisi). Di HP Xiaomi/MIUI, mungkin perlu mengizinkan "Autostart" /
  menonaktifkan penghemat baterai.
- Grafik berat hanya menampilkan label titik terakhir. Sentuh dan geser untuk
  melihat nilai titik lain.
- Sesi lama tidak dihitung ulang kalorinya saat berat berubah.

---

## Berikutnya (backlog pasca-v3)

- [ ] **F8 Widget layar utama**: latihan hari ini + progres minggu ini.
- [ ] **F9 Pengingat minum**: target harian, tombol "+1 gelas", notifikasi
      berkala. Bisa memakai ulang `ReminderScheduler`.
- [ ] **F10 Penghitung langkah**: sensor HP, masuk ke kalori harian.
- [ ] **F12 Health Connect**: kirim sesi latihan ke Google Fit/Samsung Health.
- [ ] **F11 Catatan makan**: kalori masuk vs keluar; butuh database makanan
      Indonesia (paling besar).

## Log sesi

| Tanggal | Yang dikerjakan |
|---|---|
| 22 Okt 2026 | v1, redesign, mode gelap, figur semua gerakan |
| 23 Okt 2026 | Dokumen rancangan & progres; v2: F1, F2, F3, F4, F5, F7 + 29 tes baru |
| 23 Okt 2026 | Git + push ke GitHub (Workin), README dengan 11 tangkapan layar |
| 10 Des 2026 | Brainstorming & kunci rancangan v3, setup `AGENTS.md` + `docs/agents/`, buat spec/tiket v3 & `docs/BLUEPRINT.pdf` |
| 12 Des 2026 | Pindah issue tracker agent skills ke GitHub Issues + buat label triage; pasang Android SDK & build APK release lolos (22,4 MB) |
| 13 Des 2026 | Implementasi penuh Workin v3 Fase 1–5 (114 tes lolos, 0 issues analyze, APK release 22,8 MB dengan identitas & adaptive icon Workin) |
| 14 Des 2026 | Audit & perombakan total UI anti-slop berbasis `ui-ux-pro-max` (`MASTER.md`, tema 3-tingkat, `workin_ui.dart`, `WorkinBottomDock`, `SettingsScreen`, perbaikan 4 bug visual/kontras, pembaruan screenshot v3, 130/130 tes lolos, APK 22,9 MB) |
