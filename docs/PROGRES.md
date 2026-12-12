# Progres Pengerjaan

Rancangan lengkap: [RANCANGAN.md](RANCANGAN.md). Perbarui file ini setiap
selesai satu sesi kerja.

**Status:** `[x]` selesai, `[~]` sebagian / perlu dicek, `[ ]` belum.

## Ringkasan terakhir

**12 Des 2026**: Rancangan **Workin v3** terkunci sejak 10 Des (8 kategori
fungsional, split fleksibel, pemutar pintar, 4 tab + kalender in-app & ekspor
kalender HP, notifikasi pintar, progress tracker hybrid, backup JSON, nama &
ikon launcher). Blueprint ringkas ada di [BLUEPRINT.pdf](BLUEPRINT.pdf); spec &
tiket kerja v3 ada di `.scratch/workin-v3/`.

Status kode saat ini di akhir v2: `flutter analyze` bersih, **50 tes lolos**,
dan **build APK release berhasil**
(`build/app/outputs/flutter-apk/app-release.apk`, 22,4 MB) — **belum diuji di HP
fisik**. Konfigurasi agent skills (`AGENTS.md`, `docs/agents/`, label triage)
diarahkan ke GitHub Issues (`MuhammadMirzaRalfie/Workin`).

Repo: https://github.com/MuhammadMirzaRalfie/Workin (branch `main`).

Langkah berikutnya: pasang `app-release.apk` di HP Android untuk verifikasi sisa
checklist v2, atau mulai implementasi **Fase 1 (Fondasi Pustaka & Model Data)**.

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
| F3 | Program 4 minggu | [x] | Tab Latihan → kartu "Program 4 minggu"; beranda ikut rencana |
| F4 | Latihan buatan sendiri | [x] | Tab Latihan → "Latihanku" → Buat latihan |
| F5 | Pengingat latihan | [~] | UI & jadwal selesai. Notifikasi asli belum dicoba di HP |
| F7 | Catatan berat badan | [x] | Tab Progres → "Berat badan", grafik garis |

### Perlu dicek di HP (setelah build)

- [x] Build Android lolos (`app-release.apk`, 22,4 MB). Paket baru:
      `flutter_tts` 4.2.3, `flutter_local_notifications` 19.5.0, `timezone`
      0.10.1; desugaring aktif di `android/app/build.gradle.kts`.
- [ ] Suara TTS bahasa Indonesia terdengar dan tidak terpotong. Jika HP belum
      punya suara Indonesia, unduh di Setelan → Bahasa → Text-to-speech.
- [ ] Izin notifikasi muncul saat pengingat dinyalakan (Android 13+).
- [ ] Notifikasi pengingat muncul di jam yang dipilih (coba set 2–3 menit ke
      depan). Di HP Xiaomi/MIUI, mungkin perlu mengizinkan "Autostart" /
      menonaktifkan penghemat baterai untuk app ini.
- [ ] Ikon notifikasi tampil (ikon putih barbel).
- [ ] Geser urutan gerakan di editor latihan buatan (tahan lalu geser).

### Batasan yang diketahui

- Pengingat tetap muncul walau hari itu sudah latihan.
- Jadwal pengingat bisa meleset beberapa menit (mode tidak-eksak, tanpa izin
  alarm presisi).
- Grafik berat hanya menampilkan label titik terakhir. Sentuh dan geser untuk
  melihat nilai titik lain.
- Sesi lama tidak dihitung ulang kalorinya saat berat berubah.
- Figur: push-up lebar/diamond terlihat sama dengan push-up biasa; Y-T raise
  hanya fase Y; pike push-up kaki di kursi memakai figur pike biasa.

---

## Versi 3 (Rencana Aktif — 5 Fase)

Spec induk: GitHub Issue **#1** (`.scratch/workin-v3/spec.md`) | Blueprint: [BLUEPRINT.pdf](BLUEPRINT.pdf).

| Fase | Fokus | Status | Issue GitHub |
|---|---|---|---|
| Fase 1 | 8 kategori fungsional, gerakan Pull/Core/HIIT/Mobilitas, tangga progresi, figur animasi, migrasi data | [ ] | [#3](https://github.com/MuhammadMirzaRalfie/Workin/issues/3) |
| Fase 2 | Mesin split & jadwal hari (Sen–Min), opsi mobilitas hari istirahat, catch-up, update Beranda & Latihan | [ ] | [#4](https://github.com/MuhammadMirzaRalfie/Workin/issues/4) *(blocked by #3)* |
| Fase 3 | Pemutar pintar: ganti variasi cepat, HIIT Tabata/EMOM, Kiri/Kanan otomatis, tombol +/- & pencatatan PR | [ ] | [#5](https://github.com/MuhammadMirzaRalfie/Workin/issues/5) *(blocked by #3)* |
| Fase 4 | Navigasi 4 tab, tab Kalender in-app, ekspor/sinkron Kalender HP, notifikasi kontekstual + Smart Skip + streak | [ ] | [#6](https://github.com/MuhammadMirzaRalfie/Workin/issues/6) *(blocked by #4)* |
| Fase 5 | Progress tracker hybrid (streak, keseimbangan otot, tren bulanan, PR), backup/restore JSON, ikon & nama Workin, uji HP | [ ] | [#7](https://github.com/MuhammadMirzaRalfie/Workin/issues/7) *(blocked by #5, #6)* |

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
