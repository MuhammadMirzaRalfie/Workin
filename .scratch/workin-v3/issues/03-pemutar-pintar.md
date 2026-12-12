# 03 — Fase 3: Pemutar Latihan Pintar & Pencatatan PR

Status: ready-for-agent
Category: enhancement
Blocked by: 01
Estimate: 3–4 hari kerja

## Ruang Lingkup
- Perbarui `workout_run.dart` & `workout_player_screen.dart`:
  - **Ganti variasi cepat:** tombol 1 ketuk ("Lebih ringan" / "Lebih berat") menggunakan tangga progresi `Exercise` tanpa menghentikan sesi.
  - **Format HIIT & Unilateral:** dukungan mode *Tabata* (20 dtk kerja / 10 dtk istirahat) dan *EMOM*, serta pembagian otomatis sisi **Kiri → transisi 5 dtk → Kanan** pada gerakan unilateral berdurasi.
  - **Tombol `+/-` cepat (opsional):** default otomatis terisi target repetisi/durasi, pengguna bisa geser angka cepat sebelum lanjut.
- Perbarui `WorkoutSession` & penyimpanan lokal untuk menyimpan ringkasan pencapaian gerakan (*actual reps/seconds*) dan menghitung **Personal Record (PR)** baru di layar ringkasan (`workout_summary_screen.dart`).
- Perbarui isyarat suara (`voice_coach.dart`) untuk pergantian sisi Kiri/Kanan & mode EMOM/Tabata.

## Kriteria Selesai
- Ganti variasi di tengah sesi langsung memperbarui nama, figur, dan isyarat gerakan.
- Mode Tabata, EMOM, dan sisi Kiri/Kanan berjalan akurat sesuai timer & suara.
- PR baru terdeteksi dan ditampilkan di layar ringkasan; tes unit `workout_run` & PR lolos.
