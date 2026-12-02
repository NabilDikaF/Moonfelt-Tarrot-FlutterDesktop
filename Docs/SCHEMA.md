# SCHEMA.md — Arcana Table (nama sementara)

Dokumen ini adalah **sumber kebenaran struktur** untuk agent AI: struktur folder, skema data, state aplikasi, setting, dan kontrak logika. Jika ada konflik dengan asumsi agent, dokumen ini yang menang. Jika ada hal yang tidak tercakup, **tanya, jangan menebak**.

---

## 1. Ringkasan produk

Aplikasi pembacaan tarot bergaya game untuk Windows (Flutter, output `.exe`). Target: VTuber yang membacakan tarot untuk viewer. Nuansa: simpel, modern, gelap.

Fitur inti: **arti kartu bisa ON/OFF, default OFF**, sehingga pengguna menafsirkan sendiri.

Alur: Menu (Play / Setting / Exit) → [Pertanyaan opsional] → Kocok → Sebar 78 kartu tertutup → Pilih N kartu dengan klik → Fokus → Buka kartu → Kocok ulang. **Tidak ada riwayat yang disimpan.**

## 2. Keputusan terkunci (jangan diubah tanpa persetujuan)

| Topik | Keputusan |
|---|---|
| Stack | Flutter (Dart), target Windows desktop |
| State management | Riverpod (default, menunggu konfirmasi). Logika tetap di `logic/`. |
| Jumlah kartu dipilih | Default 7, **maksimal 7**, ubah hanya lewat Setting (1–7) |
| Meja | Grid lurus 78 kartu tertutup, scroll vertikal dengan roda mouse. **Bukan kipas, bukan drag.** |
| Memilih | **Klik**. Kartu terbang ke slot. Tombol "pilih acak" hanya mengisi sisa slot. |
| Bar slot | Tetap di bawah layar, **tidak ikut scroll** |
| Membuka kartu | `Space` = berurutan kiri ke kanan. Klik = bebas urutan. Keduanya diizinkan. |
| Arti | Default **OFF**. Jika ON, arti muncul **seketika saat satu kartu dibuka** (tidak menunggu yang lain). Panel di samping. |
| Toggle arti cepat | Ada, kecil dan tidak mencolok (ikon mata di pojok) |
| Posisi kartu | Tidak ada makna posisi. Kartu bebas. |
| Reverse | Setting, default OFF, tersimpan. Dikerjakan di v0.3. |
| Riwayat | Tidak ada |
| Bahasa | Indonesia (default), Inggris lewat Setting |
| Window | Awal 1280x720. Boleh diperbesar. Rasio dikunci di antara 16:9 dan 16:10. |
| Musik | Tidak ada. Efek suara ditunda ke akhir, default OFF. |
| Data | JSON lokal. Tanpa database. |
| Animasi | 100% kode Flutter. Tanpa Lottie/Rive/video. |

## 3. Struktur folder

```
arcana_table/
  assets/
    cards/
      front/          # 78 gambar depan (webp, 720x1230), nama = id kartu
      back.webp      # 1 gambar punggung, dipakai bersama
    data/
      cards.json
      meanings_id.json
      meanings_en.json
    fonts/
  lib/
    main.dart
    app.dart
    config/
      animation_config.dart   # SEMUA angka animasi di sini
      app_constants.dart      # batas window, jumlah kartu, dll
      app_theme.dart          # warna, tipografi, radius, jarak
    models/                   # data murni, tanpa import widget
      tarot_card.dart
      card_meaning.dart
      drawn_card.dart
      app_settings.dart
    logic/                    # TANPA import package:flutter/*
      deck_service.dart       # acak Fisher-Yates
      reading_controller.dart # state alur pembacaan
      card_repository.dart    # muat JSON
    providers/                # jembatan state ke tampilan (Riverpod)
    services/
      settings_service.dart   # bungkus shared_preferences
      window_service.dart     # window_manager, clamp rasio
    screens/
      main_menu_screen.dart
      settings_screen.dart
      question_screen.dart    # v0.2
      table_screen.dart       # grid + bar slot + fokus + buka
    widgets/
      tarot_card_view.dart    # depan/belakang + flip
      card_grid.dart
      slot_bar.dart
      meaning_panel.dart      # v0.2
      shuffle_animation.dart
      circular_reshuffle_button.dart
  test/
    deck_service_test.dart
    settings_service_test.dart
  SCHEMA.md
  ASSETS.md
```

**Aturan lapisan:** `models/` dan `logic/` tidak boleh meng-import `package:flutter/*`. `providers/` hanya menjembatani logika ke tampilan. Tampilan hanya membaca state dari `logic/`. Alasan: mudah diuji dan mudah dimigrasi ke Rust/Bevy nanti.

## 4. Skema data

### 4.1 `assets/data/cards.json`

Array 78 objek. File lengkap sudah disediakan (`cards.json`).

```json
{
  "id": "wands_07",
  "suit": "wands",
  "number": 7,
  "name_en": "Seven of Wands",
  "image": "assets/cards/front/wands_07.webp"
}
```

| Field | Tipe | Aturan |
|---|---|---|
| `id` | string | unik, huruf kecil, pola di bawah |
| `suit` | enum | `major`, `wands`, `cups`, `swords`, `pentacles` |
| `number` | int | major 0–21. minor 1–14 (11 Page, 12 Knight, 13 Queen, 14 King) |
| `name_en` | string | nama kanonik |
| `image` | string | path aset. **Jangan hardcode di kode**, selalu baca dari sini. |

Pola id: `major_00` … `major_21`, `wands_01` … `wands_14`, dst.

> Catatan: gambar depan berformat WebP 720x1230 dan sudah diberi nama sesuai `id` (lihat `rename_map.md`). Jika format berubah, ubah nilai `image` dan nama berkas bersamaan. Jangan ubah `id`.

### 4.2 `assets/data/meanings_<lang>.json`

Pemetaan per bahasa, kunci = `id` kartu. Pisah dari `cards.json`.

```json
{
  "language": "id",
  "cards": {
    "wands_07": {
      "name": "Seven of Wands",
      "keywords": ["pertahanan", "keberanian", "tantangan"],
      "upright": "Situasi ini bisa menandakan adanya tekanan untuk mempertahankan sikap atau batas yang sudah dibangun. Di satu sisi terasa melelahkan saat harus berdiri teguh, namun keteguhan itu juga dapat membuka ruang keberanian dan kejelasan arah.",
      "reversed": null
    }
  }
}
```

| Field | Tipe | Aturan |
|---|---|---|
| `name` | string | nama kanonik bahasa Inggris (dipakai sama di `meanings_id.json` dan `meanings_en.json`; tampil sebagai caption meski arti OFF) |
| `keywords` | string[] | 2–4 kata kunci |
| `upright` | string | pendek: 2–3 kalimat |
| `reversed` | string \| null | boleh `null` sampai v0.3. Jika reverse aktif dan `null`, fallback ke `upright` dan catat warning. |

Aturan: jika file bahasa tidak punya suatu id, fallback ke `name_en` dan tampilkan tanpa arti. Jangan crash.

### 4.3 Setting pengguna

Disimpan lewat `SettingsService` (bungkus `shared_preferences`). Semua key punya default dan harus tahan terhadap nilai rusak (fallback ke default).

| Key | Tipe | Default | Rentang | Versi |
|---|---|---|---|---|
| `showMeaning` | bool | **false** | | v0.1 |
| `cardCount` | int | **7** | 1–7 | v0.1 |
| `language` | enum | `id` | `id`, `en` | v0.2 |
| `showCardName` | bool | true | | v0.1 |
| `allowReversed` | bool | **false** | | v0.3 |
| `cleanMode` | bool | false | | v0.2 |
| `cleanModeDelaySec` | int | 5 | 2–30 | v0.2 |
| `sfxEnabled` | bool | false | | v0.3 |
| `sfxVolume` | double | 0.5 | 0.0–1.0 | v0.3 |

## 5. Model data (kontrak)

```dart
class TarotCard {
  final String id;
  final String suit;      // 'major' | 'wands' | 'cups' | 'swords' | 'pentacles'
  final int number;
  final String nameEn;
  final String image;
}

class DrawnCard {
  final TarotCard card;
  final bool reversed;    // ditetapkan saat pengacakan, bukan belakangan
  final int tablePosition; // 0..77, posisi di grid
}
```

## 6. Kontrak pengacakan

- `DeckService.shuffle()` memakai **Fisher-Yates** dengan **`Random.secure()`**. Tidak ada seed tetap.
- Setiap kocok / kocok ulang = urutan baru dari awal (jangan menggeser urutan lama).
- Hasil acakan ditetapkan ke posisi grid 0..77 **sebelum** animasi dimulai.
- Jika `allowReversed` aktif, status `reversed` ditetapkan acak 50/50 per kartu pada saat yang sama.
- **Animasi kocok hanya visual** dan tidak memengaruhi hasil.
- "Pilih acak" memilih sisa slot dari kartu yang belum diambil, dengan `Random.secure()`.
- Rotasi kecil acak pada kartu di meja (±1–2°) **tidak boleh berkaitan dengan identitas kartu**. Semua punggung kartu identik.
- Wajib ada unit test: kocok ribuan kali, tiap kartu muncul di tiap posisi dengan frekuensi kira-kira merata.

## 7. State aplikasi

```
menu ──Play──▶ [question] ──▶ shuffling ──▶ dealing ──▶ picking ──▶ focusing ──▶ revealing
 ▲   └─Setting─▶ settings                                  │                       │
 │                                                          ▼ (jumlah slot penuh)   │
 └────────────────────── Esc ◀──────────────────────────────────────────────────────┘
                 reshuffle (tombol panah lingkaran / R): dari picking/focusing/revealing ──▶ shuffling
```

| State | Perilaku |
|---|---|
| `menu` | Tombol Play / Setting / Exit |
| `question` | Opsional, boleh dikosongkan. v0.2. Pada v0.1 dilewati. |
| `shuffling` | Animasi kocok. Input dikunci. |
| `dealing` | Kartu disebar ke grid, stagger per baris. Input dikunci. |
| `picking` | Klik kartu = terbang ke slot berikutnya. Penghitung "n / N". Tombol pilih acak aktif. |
| `focusing` | Slot penuh: meja memudar, kartu terpilih membesar ke tengah, masih tertutup. |
| `revealing` | `Space` atau klik membuka kartu. Tiap kartu terbuka dengan flip. Jika `showMeaning`, panel arti muncul seketika. |

Aturan:
- Kartu yang diambil meninggalkan siluet redup di grid. **Susunan grid tidak bergeser.**
- Kocok ulang tersedia kapan saja setelah `dealing`.
- Tidak ada penyimpanan hasil.

## 8. Layout

- **Grid meja:** jumlah kolom dihitung otomatis dari lebar window (target 10–13). Baris terakhir yang tidak penuh dibuat rata tengah. Gunakan builder lazy. Satu gambar punggung dipakai bersama.
- **Bar slot:** tetap di bawah, tidak ikut scroll, berisi N slot (N = `cardCount`), plus penghitung kecil.
- **Fokus, arti OFF:** N kartu berjejer di tengah. Nama kartu sebagai caption kecil di bawah kartu (jika `showCardName`), fade-in setelah flip selesai.
- **Fokus, arti ON:** kartu aktif besar di kiri, panel arti di kanan (nama sebagai judul, kata kunci, teks arti), N kartu kecil berjejer di bawah. Caption bawah kartu disembunyikan agar nama tidak ganda.
- **Tombol kocok ulang:** ikon panah melingkar, pojok kanan.
- **Toggle arti cepat:** ikon mata kecil di pojok, tidak mencolok.
- Layout harus fleksibel pada rasio 16:9 sampai 16:10.

## 9. Window

- Ukuran awal 1280x720. Ukuran minimum 1280x720.
- Rasio diizinkan hanya antara **16:10 (1.6)** dan **16:9 (≈1.778)**. Saat di-resize, rasio di luar rentang di-clamp.
- Gunakan paket `window_manager`. Jika kunci rasio tidak cukup, clamp manual di `window_service.dart`.
- `F11` = fullscreen.

## 10. Keybinds

| Tombol | Aksi |
|---|---|
| `Space` | Buka kartu berikutnya (kiri ke kanan) |
| `R` | Kocok ulang |
| `Esc` | Kembali ke menu |
| `F11` | Fullscreen |
| Roda mouse / `↑` `↓` / `PageUp` `PageDown` | Scroll meja |

Halaman Setting menampilkan daftar keybinds (v0.2).

## 11. Konfigurasi animasi (`animation_config.dart`)

Semua angka animasi **harus** berada di satu kelas konstanta ini, supaya mudah dituning dan dibawa ke versi lain. Nilai awal:

| Konstanta | Nilai awal |
|---|---|
| `shuffleDurationMs` | 1800 |
| `shuffleAnimatedCards` | 14 per sisi (hanya kartu teratas dianimasikan, sisanya diam) |
| `dealStaggerMs` | 12 per kartu, jeda tambahan per baris |
| `hoverLiftPx` | 10 |
| `hoverScale` | 1.05 |
| `flightDurationMs` | 450 (kartu ke slot, easing spring/ease-out) |
| `focusDurationMs` | 700 |
| `flipDurationMs` | 600 (rotasi sumbu Y, naik sedikit di tengah flip) |
| `flipLiftPx` | 12 |
| `tableTiltDegMax` | 1.5 |
| `curve` | `Curves.easeOutCubic` (satu kurva untuk semua) |
| `accentColor` | satu warna aksen saja (emas pucat) |

Prinsip: sedikit efek, tiap efek halus. Tanpa partikel berat. Performa stabil lebih penting (dipakai bersama OBS).

## 12. Gaya visual

- Gelap, minimalis. Meja gradasi atau warna solid dengan vignette tipis. Yang penting kartu terlihat jelas.
- Satu warna aksen. Tipografi bersih. Nama kartu: huruf kapital halus dengan letter-spacing.
- Punggung kartu: biru malam `#14121F` dengan garis emas `#E8A860`, **simetris 180°**. Sudut kartu dibulatkan lewat `ClipRRect` dengan radius sama untuk depan dan belakang.
- Mode bersih (v0.2): UI dan kursor menghilang otomatis setelah `cleanModeDelaySec` tanpa gerakan mouse.

## 13. Rencana versi

**v0.1 (MVP)**: menu, kocok, sebar, pilih dengan klik, pilih acak, bar slot, fokus, buka satu per satu, caption nama, kocok ulang, setting `showMeaning` dan `cardCount`, lock rasio window.
**v0.2**: panel arti + teks Indonesia/Inggris, pertanyaan opsional, mode bersih, keybinds di Setting, `F11`.
**v0.3**: kartu terbalik, efek suara opsional, polish animasi, README + GIF demo, installer, rilis.

## 14. Aturan untuk agent

1. Kerjakan **satu langkah per prompt**. Pastikan bisa dijalankan sebelum lanjut.
2. Jangan menambah fitur di luar versi yang sedang dikerjakan.
3. Jangan mengubah keputusan di bagian 2. Jika menurutmu ada masalah, sampaikan dan minta persetujuan.
4. Kunci versi dependensi di `pubspec.yaml`. Jangan upgrade tanpa izin.
5. Jangan hardcode angka animasi, path gambar, atau teks arti di widget.
6. `models/` dan `logic/` tanpa import Flutter.
7. Jelaskan singkat tiap bagian kode yang dibuat (pemilik proyek sedang belajar).
8. Jangan menambahkan aset berbayar atau berlisensi tidak jelas. Catat semua aset di `ASSETS.md`.
9. Tangani error dengan fallback yang aman (file hilang, JSON rusak, id tidak ditemukan). Jangan crash.
10. Commit kecil per langkah yang berhasil.

## 15. Di luar cakupan (jangan dibuat)

Riwayat pembacaan, akun/login, jaringan/online, musik latar, background chroma key, posisi bermakna (masa lalu/kini/depan), drag-and-drop kartu, tampilan kipas.
