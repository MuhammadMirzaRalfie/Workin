# 04 — Fase 4: Navigasi 4 Tab, Kalender & Notifikasi Pintar

Status: ready-for-agent
Category: enhancement
Blocked by: 02
Estimate: 3–4 hari kerja

## Ruang Lingkup
- Ubah `home_shell.dart` menjadi **4 Tab Bawah**: `Beranda` · `Latihan` · `Kalender` · `Progres`.
- Buat `calendar_screen.dart` (Kalender In-App):
  - Grid bulanan menampilkan hari selesai (indikator warna kategori), jadwal split mendatang, dan hari istirahat/mobilitas.
  - Ketuk tanggal untuk melihat detail sesi selesai atau langsung mulai latihan terjadwal.
- Buat layanan ekspor/sinkron lokal ke Kalender HP (`lib/services/calendar_export.dart`):
  - Generator file `.ics` (RFC 5545) untuk jadwal 4 minggu dan/atau Android Calendar Intent (tanpa login/OAuth, aman untuk Kotlin 1.8.22 / AGP 8.7).
- Upgrade `reminders.dart` menjadi **Notifikasi Pintar**:
  - Jadwalkan notifikasi per tanggal 7–14 hari ke depan dengan isi kontekstual (nama & durasi latihan hari itu).
  - **Smart Skip:** saat sesi hari ini selesai disimpan, langsung batalkan ID notifikasi hari ini.
  - **Toggle Pengingat Streak (opsional):** notifikasi malam (jam pilihan) khusus hari jadwal yang belum selesai.

## Kriteria Selesai
- Tab Kalender menampilkan riwayat & jadwal split secara akurat dan interaktif.
- Ekspor `.ics` / tambah ke Kalender HP menghasilkan event valid dengan judul & durasi latihan.
- Smart Skip & notifikasi kontekstual terverifikasi lewat tes unit `reminders`.
