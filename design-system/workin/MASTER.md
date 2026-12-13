# Workin — Master Design System (Anti-Slop Athletic Edition)

Disusun dari audit visual mendalam + `ui-ux-pro-max` (`references/pro-rules.md`, `--stack flutter`) + `design-taste-frontend` + identitas khas **Workin ("Resep Gerak")**.

## 1. Filosofi Visual
Workin adalah aplikasi latihan harian tanpa alat yang terasa **atletis, tajam, bernapas, dan berkarakter** (setara Nike Training Club / Hevy / Strava / Apple Fitness+), bukan form klinis Material 3 default.
- **Anti-Slop sejati:** hilangkan dinding kotak putih berborder 1px identik, hilangkan tumpukan `SegmentedButton` stadium Material 3, hilangkan `RadioListTile`/`SwitchListTile` telanjang, hilangkan warna ungu/lavender/neon.
- **Kedalaman terukur:** gunakan hierarki permukaan 3-tingkat (`latar` → `permukaan` → `permukaanTinggi`), tipografi angka atletis `BarlowCondensed` tabular, visual anchor nyata (`ExerciseFigure`, `WorkinProgressRing`, grafik mulus), dan micro-interaction + haptic halus.

## 2. Token Warna 3-Lapis (`lib/theme.dart`)

### Light Mode ("Studio Mineral")
| Token | Hex | Peran |
|---|---|---|
| `latar` | `#F3F5F1` | Latar kanvas studio bersih |
| `permukaan` | `#FFFFFF` | Kartu utama & permukaan terangkat |
| `permukaanTinggi` | `#E8EDE6` | Track switcher, chip/tile inset, badge netral |
| `tinta` | `#111C17` | Teks utama (>14:1) |
| `tintaPudar` | `#52635B` | Teks sekunder & metadata (>5.5:1) |
| `garis` | `#DCE3DA` | Hairline border & divider halus |
| `matras` | `#1E5B41` | Aksen primer atletis |
| `matrasDeep` | `#123C2A` | Ujung gradasi tonal pada Hero Card |
| `onMatras` | `#FFFFFF` | Teks di atas `matras` |
| `matrasTeks` | `#1B5E42` | Teks/ikon aksen di atas `latar`/`permukaan` |
| `kunyit` | `#EAA81B` | Aksen energi, CTA hero, PR, streak aktif |
| `onKunyit` | `#111C17` | Teks kontras tinggi di atas `kunyit` |
| `air` | `#2B748B` | Istirahat, pemulihan, mobilitas |
| `onAir` | `#FFFFFF` | Teks kontras WCAG AA di atas `air` |
| `bahaya` | `#C93B2B` | Aksi destruktif (Hentikan, Hapus) |

### Dark Mode ("Obsidian Forest")
| Token | Hex | Peran |
|---|---|---|
| `latar` | `#0D1411` | Kanvas gelap atletis kontras tinggi |
| `permukaan` | `#16201B` | Kartu terangkat jelas dari latar |
| `permukaanTinggi` | `#202F28` | Track switcher, tile inset, chip |
| `tinta` | `#EDF3EE` | Teks utama |
| `tintaPudar` | `#99ACA2` | Teks sekunder (>6:1) |
| `garis` | `#283931` | Hairline border & divider |
| `matras` | `#246B4D` | Primer lebih hidup di mode gelap |
| `matrasDeep` | `#15412E` | Ujung gradasi tonal Hero Card |
| `onMatras` | `#F4F8F5` | Teks di atas `matras` |
| `matrasTeks` | `#6BD09D` | Teks/ikon aksen terang |
| `kunyit` | `#F0B429` | Aksen energi & PR |
| `onKunyit` | `#0D1411` | Teks di atas `kunyit` |
| `air` | `#36839B` | Istirahat & mobilitas |
| `onAir` | `#FFFFFF` | Teks di atas `air` |
| `bahaya` | `#E86858` | Aksi destruktif |

### Palet 8 Kategori `BodyFocus` (Nol Ungu / Nol Neon)
Tetap harmonis botani-mineral di terang & gelap (`focusColor(BodyFocus)` di `AppPalette`), dengan kontras terverifikasi terhadap `permukaan` maupun saat di dalam badge tint `alpha: 0.14`.

## 3. Skala Bentuk, Jarak & Tipografi
- **Radius seragam:** `radiusSm = 10` (chip/control), `radiusMd = 16` (card/input/button), `radiusLg = 22` (hero block / bottom sheet top), `radiusPill = 999` (pill badges & switcher).
- **Spacing 4/8dp:** padding layar horizontal konsisten `20`, antar item dalam grup `10–12`, antar seksi `24–28`.
- **Tipografi:**
  - `displaySmall`: `34px` w800 (`letterSpacing: -0.8`, `height: 1.08`) untuk hero onboarding / judul besar.
  - `headlineMedium`: `28px` w800 (`letterSpacing: -0.5`).
  - `titleLarge`: `20px` w800 (`letterSpacing: -0.25`).
  - `kickerStyle(color)`: `11.5px` w700, `letterSpacing: 0.85` (hanya untuk eyebrow metadata pendek seperti tanggal/label fase/minggu).
  - `numeralStyle(size, {color})`: `BarlowCondensed` w700 tabular figures.
- **Tombol:**
  - `FilledButton`: radius `14`, tinggi `54`, 1 CTA dominan per layar/kartu.
  - `OutlinedButton`: border halus `p.garis` (atau `p.tinta.withValues(alpha: 0.22)`), tinggi `52`, TIDAK pernah memakai border hitam pekat 1.5px yang menyaingi CTA utama!
  - `BottomSheet`: radius atas `24`, `showDragHandle: true`.
  - `SnackBar`: `SnackBarBehavior.floating`, radius `12`, background kontras.

## 4. Komponen Bersama (`lib/widgets/workin_ui.dart`)
Semua layar wajib memakai komponen berikut agar satu bahasa visual (tanpa widget Material 3 default yang generik):
1. `WorkinCard`: permukaan `p.permukaan`, radius `16`, hairline border `p.garis.withValues(alpha: 0.8)`, dan di mode terang subtle ambient shadow (`Color(0x0A111C17)`, blur `16`, offset `(0, 4)`). Mendukung `onTap` dengan `InkWell` + feedback rapi.
2. `WorkinPillSwitcher<T>`: pengganti `SegmentedButton` — track `p.permukaanTinggi` radius `12`, thumb aktif `p.permukaan` (dengan shadow halus & border tipis) atau `p.tinta`, animasi `180ms easeOutCubic`, `HapticFeedback.selectionClick()`. Mendukung mode compact (`compact: true`) agar bisa ditaruh sejajar dengan judul seksi!
3. `WorkinProgressRing`: cincin progres melingkar (`CustomPainter`, stroke rounded, `TweenAnimationBuilder`) dengan konten tengah custom (angka/ikon).
4. `WorkinSectionHeader`: judul seksi kiri + aksi/switcher kanan sejajar baseline.
5. `WorkinWeekdayPicker`: barisan 7 tombol hari (`Sen`–`Min`) sejajar 1 baris, target sentuh ≥44×48dp, animasi warna halus + haptic, dipakai bersama oleh `PlanScreen` & `Settings`.
6. `WorkinBrandMark`: emblem geometris Workin (matras squircle + monogram atletis + aksen kunyit).
7. `WorkinCategoryPill`: badge kategori dengan tint `focusColor.withValues(alpha: 0.14)`, dot warna, dan label kontras tinggi.
8. `WorkinActionBar`: bottom bar menempel di bawah (`p.permukaan` + hairline border atas `p.garis` + `SafeArea`), opsional ringkasan live di atas tombol utama.
9. `WorkinEmptyState`: keadaan kosong tenang dengan ikon dalam lingkaran `p.permukaanTinggi`, judul + 1 kalimat lugas, dan opsional 1 tombol aksi.

## 5. Aturan Interaksi & Aksesibilitas (`pro-rules.md`)
- Haptic ringan (`HapticFeedback.selectionClick()` / `lightImpact()`) pada pindah tab, switcher, pilih hari, scrub grafik, toggle variasi, dan selesai sesi.
- Target sentuh ≥48×48dp pada Android (minimal 44dp pada grid padat), tidak ada tap-area mikroskopis.
- Hormati `MediaQuery.disableAnimationsOf(context)` pada semua animasi custom.
- Semua ikon kontrol punya `Semantics` / `tooltip`; warna tidak pernah menjadi satu-satunya penanda informasi.
- Uji visual di mode terang & mode gelap pada lebar 360dp–412dp: nol overflow, nol kontras gelap-di-atas-gelap.
