# VISUAL_SPEC.md — Revisi Visual dan Animasi (Tahap 1B)

Dokumen ini **menyisipkan Tahap 1B antara Tahap 1 dan Tahap 2**. Untuk urusan tampilan dan urutan animasi, dokumen ini menang atas `SCHEMA.md` bagian 11 dan 12 dan atas `ANTIGRAVITY.md` bagian 11 (warna meja). Semua larangan di `ANTIGRAVITY.md` bagian 5 tetap berlaku: tidak ada jaringan, tidak ada aset buatan agent, animasi hanya visual dan tidak menyentuh kontrak acak.

## 1. Masalah yang ditemukan pada uji manual v0.1

1. Tampilan terkesan generik: komponen Material bawaan, font sistem, semuanya sama-sama bergaris tipis, tidak ada hierarki.
2. Tidak ada desain meja: hanya gradasi ungu polos.
3. Tidak ada kedalaman: tidak ada sumber cahaya, bayangan datar, tidak ada tekstur.
4. Animasi kocok kurang menarik.
5. Animasi sebar muncul serentak per baris. Seharusnya kartu muncul **satu per satu**, seperti orang meletakkan kartu di meja.

## 2. Arah Visual: "Midnight Velvet"

Gelap, hangat, terasa seperti meja sungguhan yang disorot satu lampu. Modern lewat **kedalaman, tekstur halus, dan tipografi yang tegas**, bukan lewat banyak efek.

Prinsip:
- **Satu sumber cahaya** dari atas-tengah. Semua bayangan jatuh ke bawah dan sedikit ke samping, konsisten di semua layar.
- **Dua lapis bayangan** pada kartu dan panel (bayangan dekat yang tajam dan bayangan jauh yang lembut).
- **Selaras dengan punggung kartu:** garis emas tipis `#E8A860` sebagai motif dekorasi (bukan outline di semua elemen).
- **Hierarki jelas:** satu tombol utama berwarna emas, sisanya sekunder dan tenang.
- Jangan ada garis tepi tipis di setiap komponen. Pakai isian, bayangan, dan jarak untuk memisahkan elemen.

## 3. Token

| Token | Nilai awal | Catatan |
|---|---|---|
| Warna meja dasar | zamrud gelap `#0E1F1B` | Kontras dengan punggung kartu biru malam `#14121F` dan garis emas |
| Spotlight | Sudah ada di gambar meja (cahaya hangat dari atas-tengah). Overlay kode hanya untuk fallback, atau maksimal 15% jika gambar dipakai | Jangan menggandakan cahaya |
| Vignette | hitam 55% di tepi | Menjaga fokus ke kartu |
| Aksen emas | `#E8A860` | Satu-satunya aksen |
| Permukaan panel | `#15181F` pada 70% opasitas + blur | Efek kaca untuk slot bar dan panel |
| Teks utama / sekunder | `#F3EFE6` / `#A7ADB5` | |
| Radius | kartu 8, panel 16, tombol 12 | |

Warna meja bisa diganti lewat satu konstanta (alternatif: anggur gelap `#2A0F1A`).

## 4. Tipografi

- **Judul, nama kartu, tombol utama:** Cinzel (SemiBold dan Regular)
- **UI, label, teks arti:** Plus Jakarta Sans (Regular, Medium, SemiBold)
- Berkas `.ttf` statis disediakan manusia di `assets/fonts/`, didaftarkan di `pubspec.yaml`. **Dilarang memakai paket `google_fonts`** (butuh jaringan).
- Skala: display 56, judul 28, label 14 (huruf kapital, letter-spacing 0,12 em), isi 16, caption 12.
- Catat lisensi kedua font (SIL OFL) di `ASSETS.md`.

## 5. Desain per Layar

**Menu utama (rasa game).** Susunan tidak lagi semuanya di tengah.
- Kiri: judul "Arcana Table" (Cinzel besar) dan daftar tombol vertikal rata kiri. Play adalah tombol emas terisi dengan cahaya lembut. Setting dan Exit berupa tombol sekunder tanpa garis tepi.
- Kanan: ornamen besar dari motif punggung kartu (lingkaran, sinar, fase bulan) digambar dengan `CustomPainter`, sinar berputar sangat pelan (satu putaran sekitar 90 detik) dan beberapa bintang berkedip halus. Tanpa partikel berat.
- Latar memakai meja yang sama dengan layar permainan.

**Setting.** Panel kaca di tengah, tiap pengaturan dalam baris dengan jarak lega. Toggle dan pemilih angka dibuat sendiri (bukan `Switch` dan chip bawaan Material).

**Meja.**
- Lapisan dari bawah: gambar meja (felt, spotlight sudah menyatu di gambar) → vignette tipis → ornamen sudut emas yang digambar dengan kode. Gambar ditampilkan `BoxFit.cover` dan tidak ikut scroll.
- Gambar meja disediakan manusia (`assets/table/table.webp`). Jika berkas hilang, fallback ke gradasi dan vignette di kode.
- Slot bar menjadi **baki kaca** (blur dan isian gelap, tanpa garis tepi) dengan slot cekung. Slot yang terisi bercahaya emas tipis.
- Bayangan kartu mengikuti ketinggiannya: kartu terangkat = bayangan lebih besar dan lembut, kartu di meja = bayangan rapat.

**Komponen.** Buat komponen sendiri di `lib/widgets/` (`AppButton` primer dan sekunder, `AppToggle`, `AppChoiceChips`, `GlassPanel`). Layar tidak memakai komponen Material mentah untuk elemen yang terlihat.

## 6. Animasi

Semua angka masuk `animation_config.dart`. Satu kurva dasar (`easeOutCubic`), ditambah satu *spring* untuk pendaratan. Kedalaman palsu lewat `Transform` dengan perspektif ringan (`setEntry(3, 2, 0.0012)`), skala, dan bayangan.

### 6.1 Kocok (sekitar 2,4 detik)
1. **Masuk (0,3 dtk):** tumpukan jatuh dari atas ke tengah meja, bayangan mengecil, memantul sedikit.
2. **Potong (0,4 dtk):** tumpukan terbelah ke kiri dan kanan, masing-masing terangkat dan miring ±6°.
3. **Riffle (0,9 dtk):** kartu dari dua tumpukan bergantian menyisip ke tengah dengan lintasan melengkung, jeda 40–60 ms antar kartu. Hanya sekitar 14 kartu per sisi yang dianimasikan, sisanya tumpukan statis yang menunjukkan ketebalan.
4. **Rapikan (0,4 dtk):** dua tumpukan menyatu, ditekan sedikit (skala 0,98), bayangan merapat.
5. **Potong akhir (0,4 dtk):** sepertiga atas dipindah ke bawah, tumpukan dirapikan, memantul kecil.

Variasi kecil acak (±1,5° dan ±2 px) pada tiap kartu agar tidak terasa seperti robot. Variasi ini hanya visual.

### 6.2 Sebar: satu per satu seperti diletakkan tangan
- Kartu keluar **satu per satu** dari tumpukan di titik asal tetap. Tumpukan menipis sejalan kartu keluar, lalu hilang setelah kartu terakhir.
- Urutan kiri ke kanan per baris. Tiap kartu: terbang melengkung 260–320 ms (puncak sekitar 24 px lebih tinggi dari garis lurus), mulai dari rotasi acak ±8°, berakhir di kemiringan akhir ±1,5°, skala 1,08 menjadi 1,0 saat mendarat, bayangan dari besar menjadi rapat.
- Jeda antar kartu 45–65 ms dengan variasi acak ±15 ms. Ada jeda tambahan 80–120 ms di akhir tiap baris, seperti tangan yang berpindah posisi. Penerbangan saling tumpang tindih.
- Hanya kartu yang **terlihat di layar** yang dianimasikan satu per satu. Kartu di baris yang belum terlihat langsung diletakkan di posisinya saat animasi selesai.
- **`Space` atau klik melewati animasi** ke kondisi akhir. Penting untuk streamer yang sering kocok ulang.
- Tujuan total sekitar 2,5 detik untuk kartu yang terlihat.

### 6.3 Pilih dan fokus
- Kartu terbang ke slot dengan lintasan melengkung 450 ms, pendaratan dengan *spring*, slot menyala emas tipis. Siluet redup di grid tetap seperti sekarang.
- Fokus dan flip tidak diubah, kecuali menyesuaikan bayangan ke sistem baru.

### 6.4 Performa
`RepaintBoundary` pada kartu, satu gambar punggung bersama, blur hanya pada area slot bar dan panel (bukan seluruh layar). Jika pengukuran menunjukkan patah-patah, kurangi jumlah kartu yang dianimasikan, bukan menghapus efeknya.

## 7. Aset dari Manusia (agent dilarang membuatnya)

- `assets/table/table.webp` (sudah disediakan: felt zamrud gelap, 1920x1080, 16:9, tanpa ornamen dan tanpa bingkai agar aman dari crop)
- `assets/fonts/`: Cinzel dan Plus Jakarta Sans (berkas `.ttf` statis)

## 8. Tugas Tahap 1B

| ID | Tugas | Hasil |
| --- | --- | --- |
| V1 | Token dan tema baru, font terdaftar di `pubspec.yaml` | `app_theme.dart` memuat token Bagian 3 dan 4. Tidak ada warna atau ukuran di widget. |
| V2 | Komponen sendiri: `AppButton`, `AppToggle`, `AppChoiceChips`, `GlassPanel` | Menggantikan komponen Material yang terlihat. Tes widget. |
| V3 | Latar meja berlapis dan ornamen sudut, slot bar sebagai baki kaca | Fallback bila gambar meja hilang. Bayangan kartu dua lapis. |
| V4 | Menu utama baru dengan ornamen `CustomPainter` | Sesuai Bagian 5. Sinar berputar pelan, bintang berkedip halus. |
| V5 | Layar Setting baru | Memakai komponen V2. Perilaku Setting tidak berubah. |
| V6 | Animasi kocok v2 | Lima fase Bagian 6.1. Hasil acak tidak terpengaruh. |
| V7 | Animasi sebar v2 | Satu per satu, melewati animasi dengan `Space` atau klik. |

**Gerbang Tahap 1B:** `flutter analyze` bersih, `flutter test` lulus, alur v0.1 tidak regresi (semua tes lama lulus), tidak ada teks arti pada setting default, `models/` dan `logic/` tidak tersentuh, dan agent menyebut apa yang tidak bisa ia nilai (kehalusan animasi dan tampilan) agar manusia yang menilai.

## 9. Cara Menjalankan Tahap Ini

Sebelum menulis kode, agent membuat **storyboard singkat** untuk kocok dan sebar (urutan fase, titik asal tumpukan, tempat tumpukan menghilang) dan **menunggu konfirmasi manusia**. Tuning angka dilakukan manusia setelah versi pertama jalan.
