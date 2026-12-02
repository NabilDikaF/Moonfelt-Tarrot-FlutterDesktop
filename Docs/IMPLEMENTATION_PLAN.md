# Implementation Plan — Arcana Table

*Aplikasi pembacaan tarot (Flutter, Windows). Acuan: `PRD.md` (fitur dan perilaku) dan `SCHEMA.md` (struktur dan data).*

Rencana ini menjadi acuan AI agent untuk membangun aplikasi secara bertahap. Pekerjaan dibagi dalam **4 tahap berurutan**; tiap tugas punya ID, hasil, dan ketergantungan, dan tiap tahap ditutup dengan gerbang verifikasi. Tidak ada estimasi waktu.

## 0. Aturan Kerja untuk Agent

1. Baca `ANTIGRAVITY.md`, `PRD.md`, dan `SCHEMA.md` sebelum mengerjakan apa pun. Jika ada konflik, PRD menjadi acuan perilaku, `SCHEMA.md` menjadi acuan struktur dan data, `ANTIGRAVITY.md` menjadi acuan cara kerja dan larangan.
2. Kerjakan **satu tahap per giliran**, sesuai urutan ID tugas. Jangan memulai tahap berikutnya sebelum manusia mengonfirmasi.
3. Di akhir tahap, jalankan Gerbang Tahap dan Definition of Done, lalu laporkan: daftar berkas yang dibuat atau diubah, hasil tiap pemeriksaan (lulus, gagal, atau tidak bisa diuji), dan hal yang belum jelas.
4. Jangan mengarang nama paket, API, atau parameter. Verifikasi di pub.dev dan dokumentasi resmi, atau tanyakan.
5. Tugas dengan pelaksana **Manusia** tidak dikerjakan agent; agent berhenti dan memintanya.
6. Jangan menambah fitur di luar cakupan versi yang sedang dikerjakan.

## 1. Prasyarat (Disediakan Manusia Sebelum Tahap 1)

- [ ] Flutter SDK (channel stable terbaru), dukungan Windows desktop aktif (`flutter config --enable-windows-desktop`), dan Visual Studio dengan workload **Desktop development with C++**. `flutter doctor` bersih untuk Windows.
- [ ] Repositori Git dan nama paket proyek (default: `arcana_table`)
- [ ] 78 gambar kartu depan (WebP, 720x1230) di `assets/cards/front/`, **nama berkas = `id` kartu** seperti di `cards.json` (misalnya `wands_07.webp`). Rasio konsisten (sekitar 7:12).
- [ ] Punggung kartu `assets/cards/back.webp`, sudah di-crop ke rasio sekitar 7:12 dan sudah dicek simetri 180°
- [ ] `assets/data/cards.json` (sudah disediakan)
- [ ] Satu atau dua font berlisensi terbuka di `assets/fonts/` (atau keputusan memakai font sistem sementara)
- [ ] Konfirmasi keputusan default di `ANTIGRAVITY.md` bagian 11 (terutama state management)
- [ ] Catatan lisensi gambar kartu (boleh ditunda, tetapi wajib selesai sebelum repo dibuat publik)

Jika gambar belum lengkap, agent boleh memakai kartu placeholder (kotak bernama) agar tahap bisa berjalan, dan mencatatnya di laporan.

## 2. Struktur Repo dan Konvensi

Struktur folder lengkap ada di `SCHEMA.md` bagian 3. Ringkasnya: `lib/config`, `lib/models`, `lib/logic`, `lib/providers`, `lib/services`, `lib/screens`, `lib/widgets`, `assets/`, `test/`.

- Satu cabang `main` yang selalu bisa dibangun, dan satu cabang per tugas (contoh: `feat/shuffle-animation`).
- **`models/` dan `logic/` tidak boleh meng-import `package:flutter/*`.**
- Semua angka animasi hanya di `lib/config/animation_config.dart`. Semua path gambar dibaca dari `cards.json`.
- Setiap tugas yang memuat data (JSON, gambar, setting) wajib punya penanganan galat: berkas hilang atau rusak memakai fallback, tidak crash.
- Platform hanya Windows. Tidak ada folder `android/`, `ios/`, `web/`, `macos/`, `linux/`.

## 3. Tahap 1 — Fondasi dan Inti Permainan (v0.1)

| ID | Tugas | Hasil | Bergantung pada |
| --- | --- | --- | --- |
| 1.1 | Setup proyek Flutter **Windows saja**, struktur folder sesuai `SCHEMA.md`, dependensi terkunci di `pubspec.yaml`, tema gelap dengan satu warna aksen | `flutter analyze` bersih dan `flutter run -d windows` membuka window kosong bertema | Prasyarat |
| 1.2 | `window_service.dart`: ukuran awal 1280×720, ukuran minimum, pembatas rasio 16:10 sampai 16:9 | Window tidak bisa di-resize keluar dari rentang rasio dan di bawah minimum. Jika `window_manager` tidak cukup, agent berhenti dan bertanya sebelum memilih solusi lain. | 1.1 |
| 1.3 | `animation_config.dart` dan `app_constants.dart` | Semua konstanta awal dari `SCHEMA.md` bagian 11 tersedia, tanpa angka tersebar di widget | 1.1 |
| 1.4 | Model (`TarotCard`, `DrawnCard`, `AppSettings`) dan `CardRepository` yang memuat `cards.json` | 78 kartu termuat dan tervalidasi (id unik, jumlah 78). *Unit test* lulus. | 1.1 |
| 1.5 | `DeckService`: Fisher-Yates dengan `Random.secure()` | Fungsi `shuffle` dan pengisian sisa slot acak. *Unit test* distribusi (ribuan kocokan, tiap kartu di tiap posisi kira-kira merata). | 1.4 |
| 1.6 | `SettingsService` (bungkus `shared_preferences`) dan `AppSettings` v0.1 | `showMeaning`, `cardCount`, `showCardName` tersimpan. Nilai rusak jatuh ke default. *Unit test* lulus. | 1.4 |
| 1.7 | Menu utama dan layar Setting v0.1 | Play / Setting / Exit berfungsi. Setting mengubah dan menyimpan tiga nilai. `Esc` kembali ke menu. | 1.2, 1.6 |
| 1.8 | `TarotCardView`: sisi depan dan belakang, sudut `ClipRRect` seragam, animasi flip sumbu Y | Satu kartu bisa dibalik. Gambar depan hilang memakai placeholder bernama. | 1.3, 1.4 |
| 1.9 | `CardGrid`: grid lurus 78 kartu tertutup, kolom otomatis 10–13, baris terakhir rata tengah, scroll vertikal halus, hover naik | Grid tampil dan bisa di-scroll. Satu gambar punggung dipakai bersama. | 1.8 |
| 1.10 | Animasi kocok (riffle) | Hanya sekitar 14 kartu teratas dianimasikan. Animasi tidak memengaruhi hasil acak (urutan sudah ditetapkan sebelumnya). | 1.5, 1.8 |
| 1.11 | Animasi sebar (stagger per baris) ke posisi grid | Dari tumpukan, kartu mendarat ke grid. Input dikunci selama animasi. | 1.9, 1.10 |
| 1.12 | `ReadingController` dan state alur (`shuffling` → `dealing` → `picking` → `focusing` → `revealing`) | Transisi state sesuai `SCHEMA.md` bagian 7. Logika di `logic/`, tanpa import Flutter. *Unit test* transisi. | 1.5, 1.6 |
| 1.13 | `SlotBar` tetap di bawah, klik kartu terbang ke slot, siluet redup di grid, penghitung "n / N", tombol pilih acak | Tidak bisa melebihi N. Pilih acak hanya mengisi sisa slot. Grid tidak bergeser saat kartu diambil. | 1.9, 1.12 |
| 1.14 | Fokus: meja memudar, kartu terpilih membesar berjejer di tengah, tertutup | Transisi halus setelah slot penuh | 1.13 |
| 1.15 | Membuka kartu: `Space` berurutan kiri ke kanan, klik bebas urutan, flip, caption nama fade-in | Keduanya bisa dicampur. Caption mengikuti `showCardName`. Tidak ada teks arti. | 1.8, 1.14 |
| 1.16 | Kocok ulang: tombol panah melingkar di pojok kanan dan tombol `R` | Pembacaan baru dengan urutan baru, pilihan direset. Diabaikan saat animasi kocok atau sebar. | 1.12, 1.15 |

**Gerbang Tahap 1** (agent berhenti dan melapor setelah semua terpenuhi):

- [ ] `flutter analyze` bersih dan `flutter test` lulus
- [ ] Aplikasi berjalan di Windows (`flutter run -d windows`), tanpa folder platform lain
- [ ] Alur lengkap Menu → Play → kocok → sebar → pilih 7 → fokus → buka satu per satu → kocok ulang berjalan
- [ ] Dengan setting default, tidak ada teks arti yang tampil
- [ ] *Unit test* distribusi acak lulus
- [ ] Rasio dan ukuran minimum window terjaga
- [ ] `models/` dan `logic/` tidak mengimpor `package:flutter/*`

## 4. Tahap 2 — Fitur Pelengkap (v0.2)

| ID | Pelaksana | Tugas | Hasil | Bergantung pada |
| --- | --- | --- | --- | --- |
| 2.1 | Agent | Draf `meanings_id.json` untuk 78 kartu: `name`, `keywords` (2–4), `upright` (2–3 kalimat). Tulis orisinal, **jangan menyalin** dari buku atau situs. | Berkas valid sesuai `SCHEMA.md` 4.2, `reversed` bernilai `null` | Tahap 1 |
| 2.2 | Manusia | Tinjau dan tulis ulang `meanings_id.json` | Teks final disetujui | 2.1 |
| 2.3 | Agent | `meanings_en.json` (terjemahan dari teks final Indonesia) | Berkas valid, id sama dengan Indonesia | 2.2 |
| 2.4 | Agent | Skrip validasi data: 78 id ada di kedua bahasa, field wajib terisi | Skrip dan *test* lulus | 2.3 |
| 2.5 | Agent | `MeaningRepository`, setting `language`, fallback jika teks hilang | Ganti bahasa mengganti nama dan arti. Teks hilang tidak membuat crash. | 2.4 |
| 2.6 | Agent | Layout arti ON: kartu aktif besar di kiri, `MeaningPanel` di kanan, kartu kecil di bawah | Membuka satu kartu langsung menampilkan arti kartu itu. Klik kartu kecil mengganti fokus. | 2.5 |
| 2.7 | Agent | Toggle arti cepat (ikon mata kecil, tidak mencolok) | Mengubah `showMeaning` dan tersimpan | 2.6 |
| 2.8 | Agent | Layar pertanyaan opsional | Boleh kosong. Jika diisi, tampil kecil di atas hasil. Tidak disimpan. | Tahap 1 |
| 2.9 | Agent | Mode bersih: UI dan kursor auto-hide | Menghilang setelah jeda, muncul saat mouse bergerak. Setting `cleanMode` dan `cleanModeDelaySec`. | Tahap 1 |
| 2.10 | Agent | Halaman keybinds di Setting dan `F11` fullscreen | Daftar keybinds sesuai `SCHEMA.md` bagian 10 | Tahap 1 |

**Gerbang Tahap 2:**

- [ ] `flutter analyze` bersih dan `flutter test` lulus
- [ ] Validasi data: 78 kartu lengkap di kedua bahasa
- [ ] Setting default (arti OFF) tetap tidak menampilkan arti di mana pun
- [ ] Arti ON menampilkan arti seketika saat satu kartu dibuka
- [ ] Mode bersih dan `F11` bekerja
- [ ] Setting baru tersimpan antar sesi

## 5. Tahap 3 — Polish dan Fitur Akhir (v0.3)

| ID | Pelaksana | Tugas | Hasil | Bergantung pada |
| --- | --- | --- | --- | --- |
| 3.1 | Agent | Kartu terbalik: `allowReversed`, status ditetapkan saat pengacakan, tampilan 180°, caption "(Reversed)" | Punggung kartu tidak membocorkan orientasi. *Unit test* untuk penetapan status. | Tahap 2 |
| 3.2 | Agent | Draf teks `reversed` 78 kartu (ID dan EN) | Diisi di kedua berkas. Fallback ke `upright` jika `null`. | 3.1 |
| 3.3 | Manusia | Tinjau teks `reversed` | Teks final disetujui | 3.2 |
| 3.4 | Manusia dan Agent | Efek suara: manusia menyediakan berkas CC0 atau berlisensi jelas (kocok, klik, flip). Agent memasang pemutar dan setting `sfxEnabled` dan `sfxVolume`. | Default OFF. Nama paket audio diverifikasi di pub.dev. | Tahap 2 |
| 3.5 | Manusia | Tuning animasi: ubah angka di `animation_config.dart` sambil melihat hasil | Gerakan terasa pas. Agent hanya membantu bila diminta. | Tahap 2 |
| 3.6 | Manusia dan Agent | Ikon aplikasi `.ico` multi-ukuran: manusia menyediakan gambar, agent memasangnya di `windows/runner/resources/app_icon.ico` | Ikon tampil di `.exe` | Tahap 2 |

**Gerbang Tahap 3:**

- [ ] `flutter analyze` bersih dan `flutter test` lulus
- [ ] Kartu terbalik berfungsi dan hanya aktif jika setting ON
- [ ] Efek suara default OFF dan tidak ada musik latar
- [ ] Ikon aplikasi terpasang
- [ ] Tidak ada regresi di alur v0.1 dan v0.2

## 6. Tahap 4 — Pengujian, Rilis dan Serah Terima

| ID | Pelaksana | Tugas | Hasil |
| --- | --- | --- | --- |
| 4.1 | Agent | Uji akseptansi terhadap AC-1 sampai AC-14 di `PRD.md` bagian 7 | Tes otomatis di mana memungkinkan, sisanya daftar centang manual. Laporan lulus atau gagal per kriteria. |
| 4.2 | Agent | Uji ketahanan: JSON hilang atau rusak, gambar hilang, setting rusak, resize ekstrem | Tidak ada crash. Pesan galat jelas. |
| 4.3 | Agent | Profil performa: scroll grid, animasi kocok, dan fokus | Temuan dicatat. Optimasi bila di bawah target (misalnya `RepaintBoundary`, decode gambar sesuai ukuran, cache). |
| 4.4 | Agent | Perbaikan temuan 4.1 sampai 4.3 | Tidak ada kegagalan tersisa |
| 4.5 | Manusia | Uji di Windows fisik dan uji tangkap di OBS (window capture), termasuk saat dipakai streaming | Daftar revisi. Revisi diteruskan ke agent sebagai tugas baru. |
| 4.6 | Agent dan Manusia | Build rilis `flutter build windows --release` dan installer (Inno Setup atau `msix`, nama dan versi diverifikasi) | `.exe` dan installer berjalan di mesin tanpa Flutter |
| 4.7 | Agent dan Manusia | README (cara menjalankan, fitur, keybinds), `ASSETS.md` (sumber dan lisensi aset), lisensi repo. Manusia merekam GIF demo. | Dokumentasi siap untuk GitHub |

**Gerbang Tahap 4:** build rilis berhasil, semua kriteria akseptansi lulus, dan dokumentasi serah terima tersedia. Publikasi repo dan rilis di GitHub dilakukan manusia setelah lisensi aset dipastikan.

## 7. Definition of Done (Berlaku untuk Setiap Tugas)

- [ ] `flutter analyze` tanpa galat dan aplikasi dapat dibangun untuk Windows
- [ ] `flutter test` lulus untuk bagian yang punya tes
- [ ] `models/` dan `logic/` tanpa import Flutter
- [ ] Tidak ada angka animasi, path gambar, atau teks arti yang di-hardcode di widget
- [ ] Berkas hilang atau rusak ditangani tanpa crash
- [ ] Tidak ada fitur di luar cakupan versi (lihat `PRD.md` Lampiran A) dan tidak ada target platform lain
- [ ] Perubahan di-*commit* ke cabang tugas, dan agent melaporkan berkas yang dibuat serta hasil verifikasi

## 8. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| Agent mengerjakan beberapa tahap sekaligus | Kode sulit diverifikasi, kesalahan menumpuk | Satu tahap per giliran, berhenti di gerbang |
| Agent mengarang nama paket atau API | Build gagal | Verifikasi di pub.dev dan dokumentasi resmi, tanya bila ragu |
| Kunci rasio window tidak bisa dengan `window_manager` | Rasio bocor di luar 16:10–16:9 | Pembatas manual saat resize. Jika tetap gagal, tanya manusia (opsi: kunci satu rasio 16:9). |
| Performa grid 78 kartu dan animasi | Patah-patah saat streaming | Animasi hanya sekitar 14 kartu, `RepaintBoundary`, satu gambar punggung bersama, decode gambar sesuai ukuran |
| Ukuran aplikasi membengkak karena 78 gambar | Installer besar | WebP, resolusi dibatasi |
| Animasi kocok terasa kaku | Kesan kurang "game" | Tuning angka di `animation_config.dart` (tugas 3.5), beberapa putaran revisi itu wajar |
| Lisensi gambar kartu tidak jelas | Masalah saat repo publik | `ASSETS.md`, cek lisensi sebelum publikasi, opsi: gambar kartu tidak disertakan di repo |
| Teks arti makan waktu dan berisiko hak cipta | Menghambat versi 0.2 | Draf agent orisinal, tinjauan manusia, dikerjakan paralel dengan coding |
| Permintaan fitur baru di tengah jalan | Cakupan membengkak | Rujuk `PRD.md` Lampiran A, ajukan sebagai perubahan lingkup |
| Agent tidak bisa menguji tampilan dan OBS | Bug visual lolos | Manusia menguji di tugas 4.5 |
| Migrasi ke Bevy nanti | Menulis ulang | Logika terpisah, konfigurasi animasi terpisah, tag `v1.0-flutter` |
