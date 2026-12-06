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
| Punggung kartu (`back.webp`) | `assets/cards/back.webp` | Disediakan pemilik proyek | belum diverifikasi |
| Tekstur meja (`table.webp`) | `assets/table/table.webp` | Disediakan pemilik proyek | belum diverifikasi |
| Ikon aplikasi (`app_icon.ico`) | `windows/runner/resources/app_icon.ico` | Disediakan pemilik proyek (Tahap 3.6) | belum diverifikasi |

---

## Audio (Efek Suara — Tahap 3.4)

1. **Kocok kartu (`shuffle.wav`):**
   - **Title:** Shuffling cards (riffle) 03.WAV
   - **Creator:** VKProduktion
   - **Source:** https://freesound.org/people/VKProduktion/sounds/217503/
   - **License:** CC0 1.0 Universal (Public Domain Dedication)
   - **Changes:** Dipotong, diturunkan dari 96 kHz ke 48 kHz (16-bit mono PCM WAV), dan disusun ke durasi 2220 ms agar selaras dengan fase animasi kocok (`entry`, `cut`, `riffle`, `square`, `finalCut`). Berkas mentah disimpan lokal di `design/217503__vkproduktion__shuffling-cards-riffle-03.wav`.
   - **Lokasi:** `assets/audio/shuffle.wav`

2. **Sebar kartu (`deal.wav`):**
   - **Title:** deal-card.wav
   - **Creator:** themfish
   - **Source:** https://freesound.org/people/themfish/sounds/45812/
   - **License:** CC BY (versi pasti — mis. CC BY 3.0 / 4.0 — perlu diverifikasi manusia di halaman Freesound)
   - **Changes:** Downmix dari stereo ke mono 48 kHz 16-bit PCM WAV, high-pass filter 100 Hz, diambil 20 cuplikan slide & pendaratan kartu dan disusun ke 2850 ms untuk 4×13 kartu agar selaras dengan fase animasi sebar (`BuildDealSchedule`). Berkas mentah disimpan lokal di `design/45812__themfish__deal-card.wav`.
   - **Lokasi:** `assets/audio/deal.wav`

3. **Buka kartu (`flip.wav`):**
   - **Title:** flipCard.wav
   - **Creator:** Splashdust
   - **Source:** https://freesound.org/people/Splashdust/sounds/84322/
   - **License:** CC0 1.0 Universal (Public Domain Dedication)
   - **Changes:** Dipotong pada rentang 380–780 ms (durasi 400 ms), 44.1 kHz 16-bit mono PCM WAV, DC-removed, normalisasi puncak 0.78 dengan fade cosine 6 ms / 30 ms agar selaras titik tengah animasi flip 124 ms dan pendaratan ~290 ms. Berkas mentah disimpan lokal di `design/84322__splashdust__flipcard.wav`.
   - **Lokasi:** `assets/audio/flip.wav`

- **Efek suara lain (`klik` UI/pilih kartu):** belum tersedia.

> Catatan: Status lisensi aset bertanda **belum diverifikasi** wajib dipastikan dan kolom **Accessed** dilengkapi sebelum repositori dipublikasikan atau didistribusikan.
