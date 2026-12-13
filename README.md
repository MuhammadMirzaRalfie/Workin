# Workin

Aplikasi latihan di rumah tanpa alat khusus (mendukung perabot rumah umum:
kursi kokoh, tepi meja/kusen, handuk, dinding), berbasis riset, lengkap dengan
jadwal split fleksibel, pemutar pintar, kalender, notifikasi kontekstual, dan
pelacak progres hybrid. Dibuat dengan Flutter untuk Android. Semua data
tersimpan lokal di HP: tanpa akun, tanpa server.

<p>
  <img src="docs/screenshots/beranda-program.png" width="200" alt="Beranda dengan program 4 minggu">
  <img src="docs/screenshots/latihan-gerak.png" width="200" alt="Layar latihan saat bergerak">
  <img src="docs/screenshots/latihan-istirahat.png" width="200" alt="Layar latihan saat istirahat">
  <img src="docs/screenshots/beranda-gelap.png" width="200" alt="Beranda mode gelap">
</p>

## Fitur

- **28 program berbasis riset & 72 gerakan dalam 8 kategori fungsional.**
  Mencakup `Seluruh Tubuh`, `Tubuh Atas`, `Tubuh Bawah`, `Dorong`, `Tarik`,
  `Inti`, `HIIT & Kardio` (termasuk protokol **Tabata** & **EMOM**), serta
  `Mobilitas & Pemulihan`. Dilengkapi protokol klasik (7-Minute Workout,
  McMaster 11 menit, RCAF 5BX), rujukan ilmiah ACSM/WHO, **tangga progresi**
  (variasi lebih ringan/berat), dan figur animasi untuk seluruh 72 gerakan.
- **Mesin split & jadwal fleksibel Sen–Min.** Pilih gaya split (*Full Body*,
  *Upper/Lower*, *Push/Pull/Legs*, *Hybrid Kekuatan + HIIT/Core*, atau
  *Custom*), petakan hari latihan Sen–Min, tawarkan sesi mobilitas opsional di
  hari istirahat, serta dukung *flexible catch-up* jika ada sesi terlewat.
- **Pemutar latihan pintar yang terbaca dari jauh.** Warna layar penuh per fase
  (kunyit = gerak, biru = istirahat, hijau = pemanasan/pendinginan), ganti
  variasi 1 ketuk tanpa menghentikan sesi, format **Tabata** & **EMOM**,
  pembagian otomatis sisi **Kiri → transisi 5 dtk → Kanan** pada gerakan
  unilateral berdurasi, tombol `+/-` repetisi/durasi aktual, deteksi **Personal
  Record (PR)** di ringkasan, dan layar tetap menyala (`wakelock_plus`).
- **Panduan suara bahasa Indonesia.** Menyebut nama gerakan, target, pergantian
  sisi Kiri/Kanan, ronde Tabata/EMOM, "setengah jalan", dan hitung mundur
  "tiga, dua, satu".
- **Navigasi 4 tab & Kalender (`Beranda` · `Latihan` · `Kalender` · `Progres`).**
  Kalender bulanan in-app menampilkan riwayat selesai (indikator warna kategori)
  dan jadwal split mendatang, ditambah ekspor lokal ke Kalender HP (Android
  Calendar Intent & file `.ics` RFC 5545).
- **Notifikasi pintar.** Pengingat kontekstual 7–14 hari ke depan menyebut nama
  dan durasi latihan hari itu, **Smart Skip** otomatis membatalkan pengingat
  hari ini setelah sesi selesai, plus pengingat jaga streak opsional di malam
  hari.
- **Progress tracker hybrid.** Streak saat ini & terbaik, tren mingguan dan
  bulanan (sesi, menit, kalori MET 2024 Compendium), keseimbangan kategori otot
  (7 & 30 hari), rekor terbaik (PR) & posisi tangga progresi, grafik berat
  badan, serta riwayat sesi.
- **Latihanku & saran level.** Susun latihan sendiri (pilih gerakan, repetisi/
  durasi, urutan geser, putaran, istirahat) serta saran naik/turun level dari
  penilaian usaha setelah sesi.
- **Cadangkan & pulihkan JSON lokal.** Ekspor dan impor seluruh data aplikasi
  secara aman (tervalidasi skema) langsung dari Pengaturan.
- **Mode terang & gelap** dengan sistem desain "resep gerak" dan ikon
  launcher **Workin**.

## Tangkapan layar

| Daftar latihan | Detail program | Program 4 minggu | Latihan buatan |
|---|---|---|---|
| <img src="docs/screenshots/daftar-latihan.png" width="180"> | <img src="docs/screenshots/detail-program.png" width="180"> | <img src="docs/screenshots/program-4-minggu.png" width="180"> | <img src="docs/screenshots/latihan-buatan.png" width="180"> |

| Ringkasan latihan | Kalender | Progres & berat badan | Pengaturan |
|---|---|---|---|
| <img src="docs/screenshots/ringkasan-gelap.png" width="180"> | <img src="docs/screenshots/kalender.png" width="180"> | <img src="docs/screenshots/progres-berat.png" width="180"> | <img src="docs/screenshots/pengaturan-gelap.png" width="180"> |

## Menjalankan

Butuh Flutter 3.29 (Dart 3.7) dan Android SDK.

```bash
flutter pub get
flutter test             # 130 tes logika & tampilan
flutter run              # HP Android / emulator terhubung
flutter build apk        # APK di build/app/outputs/flutter-apk/
```

> Versi `wakelock_plus`, `flutter_tts`, dan `flutter_local_notifications`
> sengaja dikunci agar cocok dengan Kotlin 1.8 dan AGP 8.7 di proyek ini.
> Lihat [docs/RANCANGAN.md](docs/RANCANGAN.md).

## Struktur

```
lib/
  data/       pustaka 72 gerakan & 28 program berbasis riset, pose figur
  models/     gerakan, tangga progresi, program, sesi + PR, rencana split, latihan buatan, berat
  services/   timer pintar, PR tracker, kalori, statistik hybrid, suara, saran level, split builder, kalender ICS, pengingat pintar, backup JSON
  state/      AppState (penyimpanan lokal, migrasi v1/v2→v3 & pengaturan)
  screens/    Beranda, Latihan, Kalender, Progres, Pemutar, Ringkasan, Rencana, dll.
  widgets/    komponen UI (figur gerakan, grafik mingguan/bulanan, pengaturan, dll.)
docs/
  RANCANGAN.md   rancangan & keputusan teknis (v1–v3)
  PROGRES.md     progres pengerjaan, checklist uji HP & backlog
  BLUEPRINT.pdf  ringkasan cetak biru Workin v3
  agents/        konfigurasi issue tracker, label triage, dan domain docs
```

## Rujukan utama

- American College of Sports Medicine. Progression models in resistance
  training for healthy adults. *Med Sci Sports Exerc.* 2009;41(3):687–708.
- Klika B, Jordan C. High-intensity circuit training using body weight.
  *ACSM's Health & Fitness Journal.* 2013;17(3):8–13.
- Archila LR, et al. Simple bodyweight training improves cardiorespiratory
  fitness with minimal time commitment. *Int J Exerc Sci.* 2021;14(3):93–100.
- Herrmann SD, et al. 2024 Adult Compendium of Physical Activities.
  *J Sport Health Sci.* 2024;13(1):6–12.

Estimasi kalori bersifat perkiraan. Konsultasikan dengan dokter jika kamu punya
kondisi jantung, sendi, atau baru pulih dari cedera.

## Lisensi font

Plus Jakarta Sans dan Barlow Condensed memakai SIL Open Font License 1.1
(`assets/fonts/OFL-*.txt`).
