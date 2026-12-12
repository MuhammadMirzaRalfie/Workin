# 02 — Fase 2: Mesin Split & Jadwal Mingguan Fleksibel

Status: ready-for-agent
Category: enhancement
Blocked by: 01
Estimate: 2–3 hari kerja

## Ruang Lingkup
- Perbarui `TrainingPlan` & `plan_builder.dart`:
  - Pilihan gaya split: `Full Body`, `Upper/Lower`, `Push/Pull/Legs`, `Hybrid (Kekuatan + HIIT/Core)`, dan `Custom Split`.
  - Pemetaan sesi ke hari dalam seminggu (Sen–Min, mis. `[1, 3, 5]` atau `[1, 2, 4, 5]`).
  - Hari istirahat otomatis menawarkan sesi opsional *Mobilitas & Pemulihan*.
  - Logika *flexible catch-up*: sesi terlewat dapat dikerjakan keesokan harinya atau dilewati tanpa mengacaukan minggu berjalan.
- Perbarui UI `plan_screen.dart`, `programs_screen.dart` (filter 8 kategori), dan `home_screen.dart` (kartu "Latihan Hari Ini" mengikuti jadwal split / hari istirahat).

## Kriteria Selesai
- Pengguna bisa memilih gaya split + mengatur hari latihan Sen–Min dari layar Rencana.
- Beranda menampilkan jadwal sesuai hari berjalan, menawarkan mobilitas di hari istirahat, dan menangani sesi terlewat.
- Tes unit `plan_builder` untuk semua pola split & skenario *catch-up* lolos.
