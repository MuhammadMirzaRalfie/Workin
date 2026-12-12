# Spec: Workin v3 — Daily Home Workout & Progress Tracker

## Ringkasan
- **Produk:** Workin — aplikasi *daily home workout* & *progress tracker* tanpa alat khusus (mendukung perabot rumah umum: kursi kokoh, tepi meja/kusen, handuk, dinding).
- **Platform:** Android (Flutter 3.29 / Dart 3.7, offline-first tanpa akun/server).
- **Batasan teknis:** Kotlin 1.8.22, AGP 8.7; versi `wakelock_plus` (1.2.10), `flutter_tts` (4.2.3), `flutter_local_notifications` (19.5.0) tetap dikunci.

## Keputusan Terkunci
| Area | Keputusan |
|---|---|
| Alat | Tanpa alat + perabot rumah umum (kursi, meja/kusen, handuk, dinding) |
| Kategori (`BodyFocus`) | 8 kategori: `Full Body`, `Upper`, `Lower`, `Push`, `Pull`, `Core`, `HIIT & Kardio`, `Mobilitas & Pemulihan` |
| Split & Jadwal | Pilih gaya split (*Full Body*, *Upper/Lower*, *PPL*, *Hybrid*, *Custom*) + petakan ke hari Sen–Min + mobilitas opsional di hari istirahat + *catch-up* fleksibel |
| Pemutar Latihan | Ganti variasi cepat (tangga progresi), timer HIIT (*Tabata/EMOM*) & otomatis Kiri/Kanan, tombol `+/-` repetisi aktual opsional |
| Navigasi | 4 Tab: `Beranda` · `Latihan` · `Kalender` · `Progres` |
| Kalender | Kalender bulanan in-app (riwayat + jadwal + klik tanggal) + ekspor/sinkron lokal ke Kalender HP (Intent / `.ics`) |
| Notifikasi | Kontekstual (nama & durasi latihan hari ini) + *Smart Skip* (batal jika sudah latihan) + toggle pengingat jaga streak |
| Progress Tracker | Hybrid: Streak, keseimbangan otot, tren mingguan/bulanan, berat badan + PR & tangga progresi gerakan |
| Polish Wajib | Backup/Restore JSON lokal, ganti nama & ikon launcher jadi **Workin**, migrasi aman data v1/v2 |

## Di Luar Scope (Pasca-v3)
- Widget layar utama Android, pengingat minum, penghitung langkah, catatan makan, Health Connect, akun/cloud sync, iOS.

## Daftar Tiket Implementasi
1. `issues/01-pustaka-dan-model.md` — Fase 1: Fondasi Pustaka & Model Data
2. `issues/02-split-dan-jadwal.md` — Fase 2: Mesin Split & Jadwal Harian
3. `issues/03-pemutar-pintar.md` — Fase 3: Pemutar Latihan Pintar & PR
4. `issues/04-kalender-dan-notifikasi.md` — Fase 4: Tab Kalender & Notifikasi Pintar
5. `issues/05-progres-dan-polish.md` — Fase 5: Progress Tracker Hybrid & Polish Wajib
