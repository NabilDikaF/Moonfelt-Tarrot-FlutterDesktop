# ASSETS.md — Daftar Aset dan Status Lisensi (Arcana Table)

## Kartu Tarot (78 Gambar Depan)

- **Title:** 78 Tarot Cards
- **Creator:** Ashley L.
- **Source:** https://www.figma.com/file/yQeAoM73OwapusySMBjkuw
- **License:** CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)
- **Accessed:** [akan diisi manusia]
- **Changes:** Resized to 720x1230 pixels, converted to WebP, renamed by card ID. No other modifications.
- **Lokasi:** `assets/cards/front/` (`major_00.webp` – `pentacles_14.webp`)

> This application is not created, endorsed, or sponsored by the original creator.

---

## Tipografi

- **Font 1:** Cinzel (`Cinzel-Regular.ttf`, `Cinzel-SemiBold.ttf`, dll.)
  - **Lokasi:** `assets/fonts/`
  - **License:** SIL OFL 1.1 (`assets/fonts/OFL-Cinzel.txt`)
- **Font 2:** Plus Jakarta Sans (`PlusJakartaSans-Regular.ttf`, `Medium.ttf`, `SemiBold.ttf`, dll.)
  - **Lokasi:** `assets/fonts/`
  - **License:** SIL OFL 1.1 (`assets/fonts/OFL-PlusJakartaSans.txt`)

---

## Aset Lainnya (Status Lisensi)

| Aset | Lokasi | Catatan | Lisensi |
| --- | --- | --- | --- |
| Punggung kartu (`back.webp`) | `assets/cards/back.webp` | Dibuat oleh penulis proyek dengan Google Gemini dari prompt penulis | Produk: Gemini (01 December 2026). Ketentuan output: sudah diverifikasi pada 02 December 2026 |
| Tekstur meja (`table.webp`) | `assets/table/table.webp` | Dibuat oleh penulis proyek dengan Google Gemini dari prompt penulis | Produk: Gemini (01 December 2026). Ketentuan output: sudah diverifikasi pada 02 December 2026 |
| Ikon aplikasi (`app_icon.ico`) | `windows/runner/resources/app_icon.ico` | Dibuat oleh penulis proyek dengan Google Gemini dari prompt penulis; dikonversi dari `design/logo_source.jpg` (multi-ukuran 16–256 px, Tahap 3.6) | Produk: Gemini (01 December 2026). Ketentuan output: sudah diverifikasi pada 02 December 2026 |

## Card back, table texture, and app icon
- Created by the project author with Google Gemini (image generation), from the author's own prompts.
- Files: assets/cards/back.webp, assets/table/table.webp, windows/runner/resources/app_icon.ico (source: design/logo_source.jpg)
- Product used: Gemini, generated on 01 December 2026
- Terms of use for generated output: checked on 02 December 2026;
  status: Sudah diverifikasi
- These are AI-generated images, not hand-drawn works.

---

## Audio (Efek Suara — Tahap 3.4)

1. **Kocok kartu (`shuffle.wav`):**
   - **Title:** Shuffling cards (riffle) 03.WAV
   - **Creator:** VKProduktion
   - **Freesound ID:** 217503
   - **Source:** https://freesound.org/people/VKProduktion/sounds/217503/
   - **License:** CC0 1.0 Universal (Public Domain Dedication)
   - **Changes:** Dipotong, diturunkan dari 96 kHz ke 48 kHz (16-bit mono PCM WAV), digabung ke durasi 2220 ms agar selaras fase animasi kocok (`entry`, `cut`, `riffle`, `square`, `finalCut`), dan dinormalisasi (puncak 0.85). Berkas mentah disimpan lokal di `design/217503__vkproduktion__shuffling-cards-riffle-03.wav`.
   - **Lokasi:** `assets/audio/shuffle.wav`

2. **Sebar kartu (`deal.wav`):**
   - **Title:** deal-card.wav
   - **Creator:** themfish
   - **Freesound ID:** 45812
   - **Source:** https://freesound.org/people/themfish/sounds/45812/
   - **License:** belum diverifikasi (diduga CC BY; versi pasti menunggu konfirmasi pemilik proyek di halaman Freesound)
   - **Changes:** Downmix dari stereo ke mono 48 kHz 16-bit PCM WAV, difilter (high-pass 100 Hz), dipotong (20 cuplikan slide & pendaratan kartu), variasi tempo 0.94–1.07x, digabung (52 kartu 4×13 ke 2850 ms agar selaras fase animasi sebar), dan dinormalisasi (puncak 0.31, RMS aktif -30.0 dB). Berkas mentah disimpan lokal di `design/45812__themfish__deal-card.wav`.
   - **Lokasi:** `assets/audio/deal.wav`

3. **Buka kartu (`flip.wav`):**
   - **Title:** flipCard.wav
   - **Creator:** Splashdust
   - **Freesound ID:** 84322
   - **Source:** https://freesound.org/people/Splashdust/sounds/84322/
   - **License:** CC0 1.0 Universal (Public Domain Dedication)
   - **Changes:** Dipotong pada rentang 380–780 ms (durasi 400 ms), 44.1 kHz 16-bit mono PCM WAV, DC-removed, dinormalisasi puncak 0.78 dengan fade cosine 6 ms / 30 ms agar selaras titik tengah animasi flip 124 ms dan pendaratan ~290 ms. Berkas mentah disimpan lokal di `design/84322__splashdust__flipcard.wav`.
   - **Lokasi:** `assets/audio/flip.wav`

4. **Pilih kartu (`pick.wav`):**
   - **Title:** flipCard.wav (turunan cuplikan tap kartu)
   - **Creator:** Splashdust
   - **Freesound ID:** 84322
   - **Source:** https://freesound.org/people/Splashdust/sounds/84322/
   - **License:** CC0 1.0 Universal (Public Domain Dedication)
   - **Changes:** Dipotong pada rentang 640–750 ms (durasi 110 ms), 44.1 kHz 16-bit mono PCM WAV, DC-removed, dinormalisasi puncak 0.45 dengan fade cosine 4 ms / 35 ms. Berkas mentah disimpan lokal di `design/84322__splashdust__flipcard.wav`.
   - **Lokasi:** `assets/audio/pick.wav`

5. **Klik tombol UI (`click.wav`):**
   - **Title:** Banging Hands on Bottom of Wardrobe Slowly.wav
   - **Creator:** F.M.Audio
   - **Freesound ID:** 564183
   - **Source:** https://freesound.org/people/F.M.Audio/sounds/564183/
   - **License:** CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)
   - **Changes:** Diturunkan dari 96 kHz 24-bit ke 48 kHz 16-bit mono PCM WAV, difilter (high-pass 2-tahap 180 Hz), dipotong (897–996 ms), dipercepat 1.35x (75 ms), DC-removed, fade cosine 2 ms / 28 ms, dan dinormalisasi puncak 0.42. Berkas mentah disimpan lokal di `design/564183__fmaudio__banging-hands-on-bottom-of-wardrobe-slowly-click.wav`.
   - **Lokasi:** `assets/audio/click.wav`

- **Status audio Tahap 3.4:** seluruh efek suara (`shuffle`, `deal`, `pick`, `flip`, `click`) terpasang.

> Catatan: Status lisensi aset bertanda **belum diverifikasi** wajib dipastikan dan kolom **Accessed** dilengkapi sebelum repositori dipublikasikan atau didistribusikan.
