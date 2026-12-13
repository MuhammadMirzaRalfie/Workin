# Rancangan Aplikasi Home Workout

Dokumen ini mencatat apa yang dibangun, kenapa, dan keputusan teknisnya.
Status pengerjaan ada di [PROGRES.md](PROGRES.md).

## Tujuan

Aplikasi latihan di rumah untuk dipakai sendiri: latihan tanpa alat yang
berdasar riset, dipandu langkah demi langkah, plus pencatat kalori, durasi,
dan progres mingguan. Semua data disimpan di HP (tanpa akun, tanpa server).

**Bukan tujuan (untuk sekarang):** fitur sosial, akun/cloud, langganan,
video latihan.

**Anti-tujuan:** latihan tanpa dasar yang jelas, angka kalori yang dilebihkan,
layar yang ramai sampai susah dibaca saat napas ngos-ngosan.

## Prinsip

1. **Berdasar bukti.** Setiap program punya rujukan (ACSM, WHO, studi EMG ACE,
   McMaster, 7-Minute Workout, RCAF 5BX). Kalori memakai MET dari 2024
   Compendium of Physical Activities, cenderung konservatif.
2. **Terbaca dari jauh.** Saat latihan, fase dibedakan dengan warna penuh
   (kunyit = gerak, air = istirahat, matras = pemanasan/pendinginan), angka
   besar, dan sekarang juga suara.
3. **Lokal dan ringan.** `shared_preferences` untuk data, tanpa backend.

## Teknologi

- Flutter 3.29 / Dart 3.7, Material 3, Android (portrait).
- State: `ChangeNotifier` (`AppState`) + `InheritedNotifier` (`AppScope`).
- Paket: `shared_preferences`, `wakelock_plus` 1.2.10, `flutter_tts` 4.2.3,
  `flutter_local_notifications` 19.5.0, `timezone` 0.10.1.
- Versi paket sengaja dikunci: proyek Android memakai Kotlin 1.8.22 dan
  AGP 8.7. `wakelock_plus` ≥1.4 dan `flutter_tts` ≥4.2.4 butuh Kotlin 2.2 /
  minSdk 24, jadi tidak dipakai.
- Desain "resep gerak": Plus Jakarta Sans + Barlow Condensed (angka), palet
  terang/gelap di `lib/theme.dart` (`context.palette`), figur gerakan digambar
  dengan kode (`lib/widgets/exercise_figure.dart`).

## Struktur kode

| Folder | Isi |
|---|---|
| `lib/models` | Data murni: gerakan + tangga progresi, program, sesi + rekor PR, rencana split 4 minggu, latihan buatan, berat badan |
| `lib/data` | Pustaka 72 gerakan & 28 program berbasis riset (8 kategori), pose figur animasi |
| `lib/services` | Logika tanpa UI: timer pintar (HIIT/unilateral/variasi), PR tracker, kalori, statistik hybrid, isyarat suara, saran level, mesin split, ekspor `.ics`/Kalender, pengingat pintar, backup JSON |
| `lib/state` | `AppState`: penyimpanan lokal, migrasi skema (`schemaVersion = 3`) & pengaturan |
| `lib/screens`, `lib/widgets` | Tampilan 4 tab (`Beranda`, `Latihan`, `Kalender`, `Progres`) & komponen |

Layanan yang menyentuh platform (suara, notifikasi) diberi antarmuka
(`Speaker`, `ReminderScheduler`) dengan versi senyap untuk tes. `AppState`
memakai versi senyap secara default; `main.dart` memasang versi asli.

---

## Versi 1 (selesai)

- Onboarding: berat badan, level (pemula/menengah/lanjutan), target hari/minggu.
- Beranda: kartu latihan hari ini (dirotasi per hari sesuai level), ringkasan
  hari ini & minggu ini, grafik batang mingguan.
- Pustaka 19 program: 4 protokol riset seluruh tubuh + 15 program kekuatan
  (dada, perut, kaki, tubuh atas, tubuh bawah × 3 level).
- Pemutar latihan: hitung mundur, gerakan waktu & repetisi, istirahat (+20 dtk),
  pemanasan/pendinginan, layar tetap menyala, getar di pergantian fase.
- Figur animasi untuk semua gerakan, mode gelap, riwayat sesi.

## Versi 2

### F1. Panduan suara

**Kenapa:** saat plank atau push-up, mata tidak bisa ke layar.

- Diucapkan dengan TTS bawaan HP, bahasa Indonesia (`id-ID`).
- Isyarat (`voiceCue` di `lib/services/voice_coach.dart`, fungsi murni):
  - Awal latihan: "Bersiap. Gerakan pertama, {nama}."
  - Mulai gerakan inti: "{nama}, {12 kali | 10 kali per sisi | 30 detik}."
  - Mulai pemanasan/pendinginan/pemulihan: "Pemanasan, {nama}." dst.
  - Mulai istirahat: "Istirahat {n} detik. Berikutnya, {nama}."
  - Setengah waktu gerakan inti berdurasi ≥20 detik: "Setengah jalan."
  - Hitung mundur "tiga, dua, satu" di 3 detik terakhir fase berwaktu ≥10 detik.
  - Selesai: "Latihan selesai. Kerja bagus."
- Saat dijeda, suara dihentikan dan tidak ada isyarat.
- Bisa dimatikan di Pengaturan dan lewat tombol speaker di layar latihan
  (keduanya mengubah pengaturan yang sama). Default: menyala.
- Kalau mesin TTS tidak ada / bahasa Indonesia tidak tersedia, aplikasi tetap
  jalan tanpa suara (galat ditelan).

### F2. Penilaian setelah latihan & saran level

**Kenapa:** pedoman ACSM menyarankan naik beban/variasi jika latihan sudah
terasa ringan ("masih sanggup 1–2 repetisi lebih").

- Layar ringkasan bertanya "Bagaimana rasanya?": Terlalu ringan / Pas /
  Terlalu berat. Opsional; disimpan di sesi (`WorkoutSession.effort`).
- Saran (`adviseLevel` di `lib/services/progression.dart`):
  - 3 sesi terakhir yang dinilai (program pustaka, level = level pengguna)
    semuanya "terlalu ringan" → sarankan naik level (kecuali sudah lanjutan).
  - 2 sesi terakhir yang dinilai semuanya "terlalu berat" → sarankan turun
    level (kecuali sudah pemula).
  - Hanya menghitung sesi setelah level terakhir diubah dan setelah saran
    terakhir ditutup ("Nanti"), supaya saran tidak muncul terus.
  - Latihan buatan sendiri tidak ikut dihitung.
- Saran muncul di beranda (di atas kartu latihan) dan di layar ringkasan,
  dengan tombol "Ganti ke {level}" dan "Nanti".

### F3. Program bertahap 4 minggu

**Kenapa:** rotasi harian v1 tidak punya arah; progresi bertahap (overload
progresif) adalah inti model progresi ACSM.

- Satu rencana aktif: level + jumlah sesi/minggu + tanggal mulai.
- Jumlah sesi per minggu = target mingguan, dibatasi 2–6 (minimal 2 hari
  latihan kekuatan per minggu sesuai WHO/ACSM; maksimal 6 supaya ada hari
  istirahat).
- Pembagian bagian tubuh per minggu:

  | Sesi/minggu | Urutan |
  |---|---|
  | 2 | Tubuh atas, Tubuh bawah |
  | 3 | Dada, Kaki, Perut |
  | 4 | Tubuh atas, Tubuh bawah, Perut, Seluruh tubuh |
  | 5 | Dada, Kaki, Perut, Tubuh atas, Tubuh bawah |
  | 6 | Dada, Kaki, Perut, Tubuh atas, Tubuh bawah, Seluruh tubuh |

- Progresi per minggu (hanya untuk program kekuatan dan 7-Minute Workout;
  protokol riset 5BX dan McMaster dijalankan apa adanya sesuai studinya):
  - Minggu 1: takaran dasar.
  - Minggu 2: istirahat dipersingkat 10 detik (min. 10 detik).
  - Minggu 3: +1 putaran, istirahat normal.
  - Minggu 4: +1 putaran dan istirahat dipersingkat.
- Minggu berjalan dihitung dari tanggal mulai (7 hari per minggu), bukan
  minggu kalender. Sesi tercatat "selesai" jika program varian minggu itu
  diselesaikan dalam rentang minggu tersebut. Sesi yang terlewat tidak
  menggeser jadwal.
- Beranda: jika rencana aktif, kartu "latihan hari ini" menampilkan sesi
  berikutnya dari rencana. Jika target minggu ini sudah tuntas, kartu kembali
  ke rotasi harian sebagai latihan tambahan.
- Setelah minggu 4: tampil ringkasan dan tawaran memulai lagi (di level
  berikutnya jika belum lanjutan).
- Masuk dari kartu di atas tab Latihan.

### F4. Latihan buatan sendiri

- Pilih gerakan dari semua gerakan berfigur (dikelompokkan per kategori),
  atur jumlah repetisi atau detik per gerakan, urutan (geser), putaran (1–5),
  istirahat (0–60 detik), dan opsi pemanasan + pendinginan 1 menit.
- Bawaan saat gerakan ditambahkan: jika di pustaka gerakan itu berbasis
  repetisi → 10 kali (per sisi bila perlu), selain itu 30 detik.
- Disimpan sebagai `CustomWorkout` (JSON) dan diubah jadi `WorkoutProgram`
  saat dijalankan (id `custom:<id>`), jadi pemutar, kalori, figur, dan suara
  bekerja sama persis.
- Tampil di bagian "Latihanku" di tab Latihan, bisa diubah dan dihapus.
- Detail latihan buatan menampilkan panduan menyusun latihan (ACSM) alih-alih
  rujukan studi, dan tidak menampilkan level.

### F5. Pengingat latihan

- Notifikasi mingguan di jam dan hari pilihan (default 17.00; hari bawaan
  mengikuti target mingguan).
- `flutter_local_notifications` dengan jadwal tidak-eksak
  (`inexactAllowWhileIdle`) supaya tidak perlu izin alarm tepat waktu; bisa
  meleset beberapa menit, cukup untuk pengingat.
- Zona waktu: dicari lokasi di database `timezone` yang offset-nya sama dengan
  offset HP (diutamakan Asia/Jakarta, Makassar, Jayapura). Tidak perlu plugin
  tambahan; untuk negara dengan DST bisa meleset 1 jam saat pergantian musim.
- Izin notifikasi Android 13+ diminta saat pengingat dinyalakan. Jika ditolak,
  pengingat tetap mati dan muncul pesan.
- Jadwal dipasang ulang setiap aplikasi dibuka dan saat pengaturan berubah;
  setelah HP restart dipulihkan oleh receiver bawaan plugin.
- Batasan: notifikasi tetap muncul walau hari itu sudah latihan (butuh kerja
  latar belakang, ditunda).

### F7. Catatan berat badan

- Riwayat berat (`WeightEntry`: tanggal + kg). Satu entri per hari; mencatat
  lagi di hari yang sama menimpa entri hari itu.
- Mencatat berat memperbarui berat profil, sehingga perkiraan kalori latihan
  berikutnya ikut akurat. Sesi lama tidak dihitung ulang.
- Mengubah berat di Pengaturan juga masuk riwayat.
- Data lama: jika riwayat kosong tetapi berat profil ada, berat profil menjadi
  entri pertama.
- Tab Progres: berat terbaru, selisih sejak catatan pertama, grafik garis
  (≥2 catatan), dan tombol "Catat berat".

---

## Versi 3 (Selesai)

Fokus v3: variasi latihan lebih jelas (8 kategori, 72 gerakan, 28 program),
jadwal harian fleksibel berbasis split, pemutar pintar + PR, kalender 4 tab +
notifikasi pintar, pelacakan progres hybrid, backup JSON, dan identitas rilis
**Workin**. Tetap **offline-first (tanpa akun/server)**, **fokus Android**, dan
mengikuti standar desain anti-slop "resep gerak" (palet 8 kategori nol-ungu,
kartu border 1px maksimal 2 lapis, tepi horizontal konsisten 20px, target
sentuh ≥44–48dp, mode terang & gelap).

Catatan teknis v3:
- `schemaVersion = 3` di `AppState` memigrasi kategori lama (`chest` → `push`,
  `abs` → `core`, `legs` → `lower`) secara otomatis tanpa kehilangan data v1/v2.
- Ekspor Kalender HP dan berbagi file `.ics` / JSON memanfaatkan
  `MethodChannel` ringan di `MainActivity.kt` yang kompatibel penuh dengan
  Kotlin 1.8.22 & AGP 8.7 tanpa menambah plugin eksternal berat.
- Identitas Android diperbarui ke label **Workin** + adaptive icon
  (`mipmap-anydpi-v26/ic_launcher.xml` + fallback PNG `mdpi`–`xxxhdpi`).

### V3-1. Pustaka 8 Kategori Fungsional & Tangga Progresi
- **Alat:** Tanpa alat khusus + perabot rumah umum (kursi kokoh, tepi meja/kusen
  pintu, handuk, dinding).
- **Kategori (`BodyFocus` baru):** `Full Body`, `Upper`, `Lower`, `Push`
  (dada/bahu/trisep), `Pull` (punggung/bisep), `Core` (perut/obliques/punggung
  bawah/stabilitas), `HIIT & Kardio`, `Mobilitas & Pemulihan`.
- **Tangga progresi (*leverage ladder*):** Tiap pola gerak utama (push, pull,
  squat/lunge, hinge, core) terhubung ke variasi lebih ringan & lebih berat,
  dilengkapi figur animasi untuk seluruh gerakan baru.
- **Migrasi:** ID & kategori lama dipetakan aman agar riwayat v1/v2 tetap utuh.

### V3-2. Mesin Split & Jadwal Harian Fleksibel
- Pengguna memilih **gaya split** (*Full Body*, *Upper/Lower*, *Push/Pull/Legs*,
  *Hybrid Kekuatan + HIIT/Core*, atau *Custom*) dan memetakan ke hari pilihan
  (Sen–Min).
- **Hari istirahat:** menawarkan sesi opsional *Mobilitas & Pemulihan* 10–15 mnt.
- **Fleksibel terlewat:** sesi yang terlewat dapat dikerjakan keesokan harinya
  (*catch-up*) atau dilewati tanpa merusak jadwal minggu berjalan.

### V3-3. Pemutar Latihan Pintar (*Workout Player*)
- **Ganti variasi cepat:** 1 ketukan di tengah sesi untuk turun (lebih ringan)
  atau naik (lebih berat) mengikuti tangga progresi gerakan.
- **Format interval & unilateral:** dukungan mode *Tabata/EMOM* untuk HIIT,
  serta pembagian otomatis sisi **Kiri → transisi singkat → Kanan** pada gerakan
  satu sisi berdurasi.
- **Catat repetisi cepat (`+/-`):** opsional, default otomatis terisi target
  agar layar tetap bersih saat napas ngos-ngosan.

### V3-4. Navigasi 4 Tab, Kalender In-App & Sinkron Kalender HP
- **Navigasi bawah:** `Beranda` · `Latihan` · `Kalender` · `Progres`.
- **Kalender In-App:** tampilan bulanan berisi riwayat selesai (indikator
  kategori), jadwal split mendatang, dan hari istirahat/mobilitas; ketuk tanggal
  untuk lihat detail atau langsung mulai latihan hari itu.
- **Ekspor/Sinkron Kalender HP (offline):** tambahkan jadwal ke Android Calendar
  / Google Calendar lokal lewat Android Calendar Intent atau ekspor `.ics`
  (tanpa login/OAuth, menjaga kompatibilitas Kotlin 1.8.22 & AGP 8.7).

### V3-5. Notifikasi Pintar (*Smart Local Notifications*)
- **Kontekstual:** menyebut nama & durasi latihan yang dijadwalkan hari itu
  (atau ajakan mobilitas di hari istirahat).
- **Smart Skip:** jadwal dibuat per tanggal 7–14 hari ke depan; saat sesi hari
  ini selesai, ID notifikasi hari ini langsung dibatalkan otomatis (tanpa
  *background worker* berat).
- **Pengingat jaga streak (opsional):** toggle pengingat malam jika jadwal hari
  ini belum selesai.

### V3-6. Progress Tracker Hybrid & Polish Wajib
- **Analitik sesi:** *current & best streak*, tren mingguan & bulanan,
  keseimbangan kategori otot (Push/Pull/Lower/Core/HIIT/Mobilitas), berat badan.
- **Progres gerakan ringan:** *Personal Record* (PR repetisi terbanyak / tahan
  terlama) & posisi pada tangga progresi gerakan.
- **Backup & Restore JSON lokal:** ekspor/impor seluruh data aplikasi ke file
  JSON (riwayat, PR, jadwal, latihan buatan, berat badan, pengaturan).
- **Identitas aplikasi:** ganti nama launcher dari `home_workout` menjadi
  **Workin** + ikon aplikasi khusus.

---

## Ditunda (lihat PROGRES.md)

F8 widget layar utama, F9 pengingat minum, F10 penghitung langkah, F11 catatan
makan, F12 Health Connect.
