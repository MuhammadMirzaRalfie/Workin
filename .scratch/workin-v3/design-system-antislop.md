# Standar Desain Frontend Anti-Slop — Workin v3

Diadaptasi dari `design-taste-frontend` (`tasteskill 2.5.1`) ke sistem desain Flutter **Workin ("Resep Gerak")** di `lib/theme.dart`. Setiap worker yang membangun atau mengubah layar di Workin v3 **WAJIB** mematuhi aturan di bawah ini tanpa pengecualian.

## 1. Satu Sistem Ketat (One System)
- Gunakan **hanya** token dari `lib/theme.dart` (`context.palette`, `Theme.of(context).textTheme`, `numeralStyle(...)`). Jangan buat warna hardcoded acak, font baru, atau radius baru di luar skala.
- **Skala jarak (spacing):** hanya kelipatan `4, 8, 12, 16, 20, 24, 32` px.
  - Padding layar horizontal konsisten `20` px (`EdgeInsets.fromLTRB(20, 16..20, 20, 32)`) sehingga tepi kiri & kanan semua blok sejajar (*equal edges*).
  - Jarak antar kartu `12` px; jarak antar seksi `24–28` px.
- **Skala radius:**
  - `16` px hanya untuk blok hero utama (seperti kartu Latihan Hari Ini).
  - `12` px untuk kartu permukaan (`permukaan`), tombol utama/sekunder, dan input.
  - `8` px untuk chip, badge, dan sel kalender.
- **Satu resep kartu:** latar `p.permukaan`, border 1px `p.garis`, radius `12` (tanpa drop shadow berlebihan, tanpa gradient hiasan, tanpa blur/glassmorphism).
- **Maksimal 2 lapis kotak (no box-in-box nesting):** jangan menaruh kartu berbingkai di dalam kartu berbingkai lain. Gunakan `Divider` 1px (`p.garis`) dan ruang napas untuk memisahkan baris.

## 2. Warna Netral & Anti-Slop (Zero Violet / Zero Neon)
- **90–95% antarmuka tetap netral** (`p.latar` `#EEF1EC` / `#17231D` dan `p.permukaan` `#FFFFFF` / `#213129`, teks `p.tinta`, garis `p.garis`).
- **DILARANG KERAS memakai warna ungu, violet, atau lavender** (hue 270°–330°), serta dilarang memakai gradient neon/pelangi AI-slop.
- **Satu aksen utama:** `p.matras` (`#2F6B4F`) untuk aksi utama & status aktif, `p.kunyit` (`#E3A92B` / `#CF9A2E`) untuk fase kerja & penanda sorotan, `p.air` (`#4A90A4` / `#3B7A8C`) untuk istirahat & pemulihan.
- **Palet 8 Kategori `BodyFocus`** (tambahkan sebagai helper/extension terpusat di `lib/theme.dart`, harmonis dengan *resep gerak* untuk mode terang & gelap, tanpa ungu/neon):
  - `fullBody`: Matras (`#2F6B4F` terang / `#7CC29E` gelap)
  - `upper`: Batu Biru (`#3D6B7E` terang / `#7AB0C4` gelap)
  - `lower`: Terakota (`#B85D3B` terang / `#DF8B6B` gelap)
  - `push`: Kunyit Tua (`#C4891A` terang / `#E3B24C` gelap)
  - `pull`: Pinus Dalam (`#2B5849` terang / `#6DB099` gelap)
  - `core`: Zaitun (`#6E7F3B` terang / `#A8BC6B` gelap)
  - `hiit`: Bata Hangat (`#B54434` terang / `#E27868` gelap)
  - `mobility`: Air Tenang (`#4A90A4` terang / `#78BCCF` gelap)
- **Kontras:** teks isi ≥7:1 (`p.tinta`), teks meta/sekunder ≥4.5:1 (`p.tintaPudar`), angka/judul besar ≥3:1. Wajib uji visual & keterbacaan pada **mode terang dan gelap**.

## 3. Tipografi & Angka
- Font tetap `PlusJakartaSans` (teks) dan `BarlowCondensed` tabular (`numeralStyle`) untuk angka besar (timer, repetisi, kalori, streak, durasi).
- **Sentence case di semua tempat:** dilarang memakai ALL-CAPS dengan letter-spacing lebar untuk label seksi atau badge.
- **Ukuran minimum:** jangan ada teks penting di bawah `12` px; teks isi yang dibaca minimal `14–16` px.
- **Angka tidak pernah terpisah dari satuannya** (contoh: `15 mnt`, `×12`, `4 hari`, `180 kkal`).
- **Terbaca dari lantai (Pemutar Latihan):** angka hitung mundur & target repetisi besar, kontras tinggi di atas blok warna fase penuh (`kunyit`, `air`, `matras`).

## 4. Tombol, Navigasi & Target Sentuh
- **Satu pasangan tombol:**
  - `FilledButton` untuk 1 aksi utama per layar/kartu.
  - `OutlinedButton` untuk aksi sekunder.
  - `TextButton` untuk aksi ringan.
  - Maksimal **1 tombol terisi penuh (`FilledButton`)** sebagai aksi primer per tampilan/blok agar hierarki jelas.
- **Target sentuh minimum `48x48` dp** (minimal `44` dp untuk kontrol rapat seperti tombol `+/-` atau sel kalender, dengan jarak aman antar kontrol).
- **Navigasi 4 tab (`NavigationBar`):** label 1 kata yang jelas dan tidak terpotong: `Beranda`, `Latihan`, `Kalender`, `Progres`. Tanpa floating pill melayang.

## 5. Copywriting Jelas, Lugas & Anti-Slop (Bahasa Indonesia)
- **Polos dan langsung ke inti:** tulis seperti kalimat yang diucapkan ke manusia. Hindari jargon pemasaran/AI-slop ("Revolusioner", "Maksimalkan potensimu", "Transformasi tubuhmu", "Perjalanan kebugaranmu").
- **Heading menamai bendanya:** contoh `Jadwal minggu ini`, `Keseimbangan otot (30 hari)`, `Rekor terbaik`, `Cadangkan data`. Bukan kalimat puitis atau tanda seru berlebihan.
- **Tombol memakai kata kerja + objek:** contoh `Mulai latihan`, `Simpan jadwal`, `Ganti lebih ringan`, `Ekspor ke kalender`, `Pulihkan cadangan`. Dilarang tombol samar seperti `Lanjut yuk!` atau `Lihat selengkapnya`.
- **Satu fakta nyata di layar utama:** tampilkan durasi, jumlah sesi, target hari, atau streak nyata dari data lokal — tidak pernah angka palsu/placeholder.
- **Keadaan kosong (empty state):** tenang, 1–2 kalimat informatif + 1 tindakan jelas (tanpa ilustrasi klise atau kalimat bertele-tele).

## 6. Gerakan & Interaksi Tenang (Quiet Motion)
- Tidak ada fade-in per baris/kartu saat menggulir, tidak ada parallax teks, tidak ada kartu miring/tilt, tidak ada animasi berkedip acak.
- Transisi status (ganti variasi latihan, pilih tanggal kalender, toggle minggu/bulan) memakai transisi halus & singkat (`150–250ms`, `Curves.easeOutCubic`) atau `AnimatedSwitcher` sederhana yang tetap menghormati `MediaQuery.disableAnimationsOf(context)`.
- Figur animasi gerakan (`ExerciseFigure`) tetap menjadi satu-satunya animasi siklik bermakna di pemutar latihan.

## 7. Checklist Verifikasi Setiap Layar Baru/Diubah
Sebelum menyelesaikan task, worker wajib memeriksa:
1. Tepi kiri & kanan semua seksi sejajar (`20` px), tidak ada overflow horizontal di layar sempit (360dp).
2. Tidak ada warna violet/lavender, tidak ada box-in-box >2 lapis, tidak ada teks <12px atau ALL-CAPS tracked.
3. Hanya 1 aksi primer mencolok per layar/kartu; seluruh tombol/kontrol memiliki target sentuh ≥44–48dp dan label aksesibilitas (`Semantics` / `tooltip`) untuk tombol ikon-only.
4. Mode terang dan mode gelap sama-sama kontras dan bersih.
5. `flutter analyze` nol warning/error dan semua unit + widget test lolos.
