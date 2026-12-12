# 01 — Fase 1: Fondasi Pustaka 8 Kategori & Model Data

Status: ready-for-agent
Category: enhancement
Estimate: 2–3 hari kerja

## Ruang Lingkup
- Perbarui `BodyFocus` (`lib/models/exercise.dart`) menjadi 8 kategori: `fullBody`, `upper`, `lower`, `push`, `pull`, `core`, `hiit`, `mobility`.
- Tambah pustaka gerakan & program baru (`lib/data/workout_library.dart`):
  - **Pull** (punggung/bisep): doorframe/table inverted row, towel row, floor pull, superman, Y-T-W raise.
  - **Core** (stabilitas & punggung bawah): dead bug, hollow hold, side plank, bird-dog.
  - **HIIT & Kardio**: protokol Tabata, EMOM, sirkuit kardio.
  - **Mobilitas & Pemulihan**: sesi 10–15 mnt (world's greatest stretch, cat-cow, cossack squat, scapular wall slide).
- Tambah metadata **tangga progresi** (*easierId* / *harderId* / *progressionGroup*) pada `Exercise`.
- Tambah figur animasi (`lib/data/exercise_poses.dart`) untuk seluruh gerakan baru & perbaiki figur yang sebelumnya berbagi pose.
- Tambah migrasi aman data lama di `AppState` (mapping fokus/ID lama `chest` → `push`, `abs` → `core`, `legs` → `lower`).

## Kriteria Selesai
- Semua 8 kategori punya program lengkap di level Pemula, Menengah, Lanjutan (kecuali protokol baku/mobilitas sesuai sifatnya).
- Setiap gerakan di pustaka memiliki figur animasi valid.
- Tes unit migrasi data v1/v2 → v3 lolos; `flutter analyze` bersih.
