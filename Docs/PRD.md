# Product Requirements Document (PRD) — Arcana Table

*Aplikasi pembacaan tarot bergaya game untuk Windows (Flutter). "Arcana Table" adalah nama sementara. Acuan struktur dan data: `SCHEMA.md`.*

## 1. Ringkasan Produk

Arcana Table adalah aplikasi desktop Windows (`.exe`) bergaya game: menu utama, meja dengan 78 kartu tarot tertutup, animasi kocok dan sebar, lalu pengguna memilih kartu dengan klik dan membukanya satu per satu.

**Pembeda utama:** tafsir kartu bisa **dimatikan**. Default-nya **OFF**, sehingga pengguna (pembaca tarot) menafsirkan sendiri. Jika dinyalakan, arti kartu muncul di panel samping.

Aplikasi ini juga proyek portofolio publik di GitHub, jadi kode harus rapi, teruji, dan mudah dibaca.

## 2. Tujuan dan Non-Tujuan

**Tujuan**
1. Pengalaman terasa seperti game: halus, simpel, modern.
2. Keacakan adil dan tidak bisa ditebak dari tampilan.
3. Nyaman dipakai saat streaming: kontrol keyboard, UI bisa hilang otomatis, ukuran window mudah ditangkap OBS.
4. Kode terstruktur dengan logika terpisah dari tampilan, agar mudah diuji dan dimigrasi ke engine lain nanti.

**Non-tujuan** (lihat juga Lampiran A)
- Bukan aplikasi online, tanpa akun, tanpa riwayat pembacaan.
- Bukan alat ramalan "resmi": teks arti bersifat hiburan dan referensi.

## 3. Pengguna dan Skenario

| Pengguna | Kebutuhan |
|---|---|
| **VTuber / streamer** (pengguna utama) | Membacakan tarot untuk viewer, sambil mengobrol dengan chat. Perlu kontrol cepat dan tampilan bersih. |
| **Viewer** (tidak memegang aplikasi) | Ingin memilih kartu sendiri. Streamer mengklik kartu yang ditunjuk viewer. |
| **Pengguna umum** | Membaca tarot untuk diri sendiri dengan atau tanpa teks arti. |
| **Developer (pemilik proyek)** | Portofolio dan sarana belajar. |

**Skenario utama (arti OFF):** streamer menekan Play, kartu dikocok dan disebar. Viewer menyebut posisi kartu, streamer mengklik 7 kartu satu per satu (atau menekan pilih acak untuk mengisi sisa). Kartu berkumpul di tengah, tertutup. Streamer menekan `Space` atau mengklik untuk membuka kartu satu per satu dan menafsirkannya sendiri. Tombol kocok ulang memulai sesi baru.

**Skenario arti ON:** sama, tetapi begitu satu kartu dibuka, arti langsung tampil di panel samping.

## 4. Ruang Lingkup per Versi

| Versi | Isi |
|---|---|
| **v0.1 (MVP)** | Menu, kocok, sebar, pilih dengan klik, pilih acak, bar slot, fokus, buka satu per satu, caption nama kartu, kocok ulang, Setting (`showMeaning`, `cardCount`, `showCardName`), kunci rasio window |
| **v0.2** | Panel arti dan teks Indonesia/Inggris, toggle arti cepat, pertanyaan opsional, mode bersih, daftar keybinds, `F11` |
| **v0.3** | Kartu terbalik, efek suara opsional, polish animasi, ikon, installer, README dan rilis |

Fitur di luar tabel ini **tidak dikerjakan** (Lampiran A).

## 5. Persyaratan Fungsional

### 5.1 Menu dan Navigasi
| ID | Persyaratan | Versi |
|---|---|---|
| FR-01 | Menu utama memiliki tombol **Play**, **Setting**, **Exit**. | v0.1 |
| FR-02 | Exit menutup aplikasi. | v0.1 |
| FR-03 | `Esc` dari meja atau Setting kembali ke menu. | v0.1 |

### 5.2 Setting
| ID | Persyaratan | Versi |
|---|---|---|
| FR-04 | Setting tersimpan antar sesi: `showMeaning` (default **OFF**), `cardCount` (1–7, default **7**), `showCardName` (default ON). | v0.1 |
| FR-05 | `language` (`id`/`en`, default `id`). | v0.2 |
| FR-06 | Halaman Setting menampilkan daftar keybinds. | v0.2 |
| FR-07 | `cleanMode` dan `cleanModeDelaySec`. | v0.2 |
| FR-08 | `allowReversed` (default **OFF**). | v0.3 |
| FR-09 | `sfxEnabled` (default OFF) dan `sfxVolume`. | v0.3 |

Perubahan `cardCount` berlaku pada pembacaan berikutnya, bukan pembacaan yang sedang berjalan.

### 5.3 Meja
| ID | Persyaratan | Versi |
|---|---|---|
| FR-10 | Setelah Play, kartu dikocok dengan animasi, lalu 78 kartu **tertutup** disebar di meja sebagai **grid lurus** (bukan kipas). | v0.1 |
| FR-11 | Jumlah kolom otomatis menyesuaikan lebar window (10–13). Baris terakhir yang tidak penuh rata tengah. | v0.1 |
| FR-12 | Meja bisa di-scroll vertikal: roda mouse (halus), `↑` `↓`, `PageUp` `PageDown`. Scrollbar tipis dan auto-hide. | v0.1 |
| FR-13 | Kartu yang di-hover naik sedikit. | v0.1 |
| FR-14 | Urutan kartu ditetapkan acak sebelum animasi dimulai, mengikuti kontrak di `SCHEMA.md` bagian 6. | v0.1 |

### 5.4 Pemilihan
| ID | Persyaratan | Versi |
|---|---|---|
| FR-15 | **Klik** kartu: kartu terbang ke slot kosong berikutnya di bar slot. Tidak ada drag. | v0.1 |
| FR-16 | Bar slot tetap di bawah layar, **tidak ikut scroll**, berisi N slot dan penghitung "n / N". | v0.1 |
| FR-17 | Kartu yang diambil meninggalkan siluet redup. Susunan grid tidak bergeser. | v0.1 |
| FR-18 | Tombol **pilih acak** hanya mengisi sisa slot (memakai `Random.secure()`). Tombol nonaktif saat slot penuh. | v0.1 |
| FR-19 | Tidak bisa memilih lebih dari N. Klik pada kartu yang sudah diambil diabaikan. | v0.1 |

### 5.5 Fokus dan Membuka Kartu
| ID | Persyaratan | Versi |
|---|---|---|
| FR-20 | Saat slot penuh: meja memudar, N kartu terpilih membesar dan berjejer di tengah, **masih tertutup**. | v0.1 |
| FR-21 | `Space` membuka kartu tertutup berikutnya dari kiri ke kanan. Klik membuka kartu mana saja. Keduanya boleh dicampur. | v0.1 |
| FR-22 | Kartu terbuka dengan animasi flip. Jika `showCardName` ON dan `showMeaning` OFF, nama kartu tampil sebagai caption kecil di bawah kartu (fade-in setelah flip). | v0.1 |
| FR-23 | Setelah semua terbuka, tampilan tetap sampai kocok ulang. | v0.1 |
| FR-24 | Tombol kocok ulang (panah melingkar, pojok kanan) dan tombol `R` memulai pembacaan baru dengan urutan acak baru. Semua pilihan direset. | v0.1 |

### 5.6 Arti Kartu
| ID | Persyaratan | Versi |
|---|---|---|
| FR-25 | Dengan `showMeaning` OFF, **tidak ada teks arti di mana pun**. Hanya kartu (dan caption nama jika aktif). | v0.1 |
| FR-26 | Dengan `showMeaning` ON: begitu satu kartu dibuka, kartu itu tampil besar di kiri, panel arti di kanan (nama sebagai judul, kata kunci, teks arti), dan N kartu kecil di bawah. **Tidak menunggu kartu lain.** Klik kartu kecil mengganti kartu yang dibahas. | v0.2 |
| FR-27 | Toggle arti cepat berupa ikon mata kecil di pojok, tidak mencolok. | v0.2 |
| FR-28 | Teks arti dan nama kartu mengikuti `language`. Jika teks suatu kartu tidak ada, tampilkan nama saja tanpa crash. | v0.2 |

### 5.7 Window
| ID | Persyaratan | Versi |
|---|---|---|
| FR-29 | Ukuran awal 1280×720. Boleh diperbesar (Full HD ke atas). Ukuran minimum 1280×720. | v0.1 |
| FR-30 | Rasio window dibatasi di antara 16:10 dan 16:9. | v0.1 |
| FR-31 | `F11` untuk fullscreen. | v0.2 |

### 5.8 Pelengkap
| ID | Persyaratan | Versi |
|---|---|---|
| FR-32 | Layar pertanyaan opsional ("Apa yang ingin kamu tanyakan?"). Boleh dikosongkan. Jika diisi, tampil kecil di atas hasil. Tidak disimpan. | v0.2 |
| FR-33 | Mode bersih: UI dan kursor menghilang setelah `cleanModeDelaySec` tanpa gerakan mouse, muncul lagi saat mouse digerakkan. | v0.2 |
| FR-34 | Kartu terbalik: dengan `allowReversed` ON, tiap kartu terbalik dengan peluang 50% (ditetapkan saat pengacakan), tampil diputar 180°, caption bertanda "(Reversed)", arti memakai teks `reversed`. | v0.3 |
| FR-35 | Efek suara (kocok, klik, flip), default OFF. | v0.3 |

## 6. Data dan Skema

Struktur data (kartu, teks arti, setting), model, kontrak pengacakan, state aplikasi, layout, dan konfigurasi animasi ada di **`SCHEMA.md`**. Jika PRD dan `SCHEMA.md` berbeda: perilaku mengikuti PRD, struktur data mengikuti `SCHEMA.md`.

## 7. Kriteria Akseptansi

| ID | Kriteria | Cara uji | Versi |
|---|---|---|---|
| AC-1 | Alur Menu → Play → kocok → 78 kartu tertutup di grid berjalan, dan grid bisa di-scroll sampai baris terakhir. | Manual | v0.1 |
| AC-2 | Memilih lewat klik mengisi slot berurutan. Tidak bisa melebihi `cardCount`. Pilih acak hanya mengisi sisa slot. | Manual + unit test logika | v0.1 |
| AC-3 | Dengan setting default, **tidak ada teks arti** yang tampil. | Manual | v0.1 |
| AC-4 | `Space` membuka kartu dari kiri ke kanan, klik membuka kartu mana saja, keduanya bisa dicampur. | Manual | v0.1 |
| AC-5 | Kocok ulang menghasilkan urutan baru dan mereset pilihan. | Manual + unit test | v0.1 |
| AC-6 | Uji statistik: setelah ribuan kocokan, tiap kartu muncul di tiap posisi dengan frekuensi kira-kira merata. | Unit test otomatis | v0.1 |
| AC-7 | Rasio window tidak bisa keluar dari rentang 16:10 sampai 16:9. Ukuran minimum 1280×720. | Manual | v0.1 |
| AC-8 | Setting tersimpan setelah aplikasi ditutup dan dibuka lagi. File setting rusak tidak membuat crash. | Manual + unit test | v0.1 |
| AC-9 | Dengan arti ON, membuka satu kartu langsung menampilkan arti kartu itu saja. | Manual | v0.2 |
| AC-10 | Ke-78 kartu punya teks arti Indonesia dan Inggris, atau fallback aman. | Skrip validasi data | v0.2 |
| AC-11 | Mode bersih menyembunyikan UI dan kursor, lalu menampilkannya kembali saat mouse bergerak. | Manual | v0.2 |
| AC-12 | Kartu terbalik tampil 180°, dan punggung kartu tidak membocorkan orientasi. | Manual | v0.3 |
| AC-13 | `flutter build windows --release` berhasil dan `.exe` berjalan di Windows tanpa Flutter terpasang. | Manual | v0.3 |
| AC-14 | Aplikasi tertangkap normal oleh OBS (window capture) dan tetap lancar. | Manual (manusia) | v0.3 |

## 8. Kebutuhan Non-Fungsional

- **Performa:** target 60 fps di laptop biasa saat grid 78 kartu dan animasi. Hanya sebagian kecil kartu (sekitar 14) yang dianimasikan saat kocok.
- **Offline penuh:** tanpa jaringan, tanpa telemetri, tanpa akun.
- **Privasi:** pertanyaan pengguna hanya ada di memori dan tidak disimpan.
- **Ketahanan:** file JSON hilang atau rusak, gambar kartu hilang, atau setting rusak tidak boleh membuat aplikasi crash. Gunakan fallback dan pesan yang jelas.
- **Ukuran aplikasi:** gambar kartu dalam WebP 720x1230.
- **Keterbacaan kode:** logika terpisah dari tampilan, angka animasi dan path aset tidak di-hardcode di widget.

## 9. Keputusan Terbuka

| Hal | Status |
|---|---|
| Nama aplikasi final | "Arcana Table" sementara. Cek ketersediaan sebelum rilis. |
| Lisensi repo dan aset | Ditunda. Gambar kartu dari Figma Community perlu dicek lisensinya sebelum repo dipublikasikan. Punggung kartu dan ikon dibuat dengan Gemini. |
| Font | Belum dipilih. Gunakan font berlisensi terbuka yang disertakan di aplikasi. |
| Teks arti 78 kartu | Draf oleh agent, ditinjau dan ditulis ulang oleh manusia. Jangan menyalin dari buku atau situs. |
| Warna meja | Belum final. Syarat: kartu harus jelas terlihat, termasuk punggung kartu yang gelap. |

## Lampiran A — Di Luar Cakupan

Tidak dikerjakan dalam v0.1–v0.3, dan hanya masuk jika ada keputusan baru:

- Riwayat atau penyimpanan hasil pembacaan
- Musik latar
- Background hijau (chroma key) atau window transparan
- Posisi kartu bermakna (masa lalu, sekarang, dan sebagainya) atau jenis spread lain
- Tampilan kipas atau drag-and-drop kartu
- Jumlah kartu lebih dari 7
- Nama viewer pada hasil
- Akun, sinkronisasi cloud, fitur online, atau AI yang menafsirkan kartu
- Target selain Windows (web, Android, iOS, macOS, Linux)
- Migrasi ke Bevy/Rust: proyek terpisah setelah versi Flutter selesai
