# Moonfelt: a tarot reading table

**Ringkasan (Bahasa Indonesia):** **Moonfelt** adalah aplikasi pembacaan tarot desktop Windows offline bergaya game yang dirancang nyaman untuk VTuber/streamer maupun pembaca mandiri. Pembeda utamanya adalah tafsir kartu bawaan berstatus **OFF** agar pembaca dapat menafsirkan sendiri (dan bisa dinyalakan instan lewat ikon mata), lengkap dengan 78 kartu Rider–Waite–Smith, kartu terbalik opsional, mode bersih otomatis untuk OBS, efek suara opsional (bawaan menyala 50%, tanpa musik latar), serta teks arti dwibahasa Indonesia & Inggris.

---

A game-styled offline Windows tarot reading table designed for VTubers, livestreamers, and solo readers. Unlike automated fortune-telling apps, Moonfelt keeps card interpretations **OFF by default**, giving readers an authentic physical-feeling card table while keeping bilingual meanings one click away.

> [!NOTE]
> *Screenshots and demo GIF will be added after final manual release verification. All README visual media live under `screenshots/`.*
>
> - Demo GIF: `screenshots/demo.gif` *(placeholder)*
> - Main Menu: `screenshots/main_menu.png` *(placeholder)*
> - Card Table Grid: `screenshots/table_grid.png` *(placeholder)*
> - Focus & Meaning Split View: `screenshots/focus_meaning.png` *(placeholder)*

---

## Features

- **Interpretations can be turned OFF (default OFF):** Read purely from the cards, or toggle the side meaning panel at any time with the corner eye button.
- **Full 78-card tarot deck:** 22 Major Arcana + 56 Minor Arcana, shuffled fairly using cryptographically secure randomness (`Random.secure()`).
- **Optional reversed cards:** When enabled in Settings (default OFF), each card has a 50% chance to appear reversed (`180°` rotated front face; card backs stay identical).
- **Clean Mode for streaming:** Automatically fades out table UI controls and the mouse cursor after a configurable idle delay (`2–30s`), reappearing immediately on mouse movement; locked between `16:10` and `16:9` (min `1280x720`) with `F11` fullscreen for clean OBS Window Capture.
- **Optional sound effects (default ON at 50%):** Tactile shuffle, deal, card pick, flip, and UI click sounds. **No background music (BGM)** or auto-playing audio so streamers keep full control of their own audio mix.
- **Bilingual meanings:** Full 78-card interpretations (upright & reversed) in **Indonesian (`id`)** and **English (`en`)**.

---

## Installation (Windows 10 / 11 x64)

Download `Moonfelt-Setup-v1.0.0.exe`, `Moonfelt-v1.0.0-portable.zip`, and `SHA256SUMS.txt` from the GitHub Release assets.

### Option 1: Installer (Recommended)
1. Run `Moonfelt-Setup-v1.0.0.exe`.
2. Installs per-user under `%LOCALAPPDATA%\Programs\Moonfelt` without requiring Administrator privileges, creates a Start Menu shortcut (desktop shortcut is unchecked by default), and includes an uninstaller.
3. **Note on uninstalling:** Following standard Windows convention, the uninstaller removes application files and Start Menu shortcuts while preserving your saved preferences at `%APPDATA%\N4vylin's\Moonfelt\shared_preferences.json`. Delete that folder manually only if you want a clean reset.

### Option 2: Portable ZIP
1. Extract `Moonfelt-v1.0.0-portable.zip` to any folder.
2. Run `moonfelt.exe`.

### Windows SmartScreen & Checksum Verification
- **SmartScreen notice:** Because release binaries are not signed with a paid EV code-signing certificate, Windows SmartScreen may show *"Windows protected your PC"*. Click **More info**, verify the SHA-256 checksum below matches `SHA256SUMS.txt`, then click **Run anyway**.
- **Verify SHA-256 in PowerShell:**
  ```powershell
  Get-FileHash .\Moonfelt-Setup-v1.0.0.exe -Algorithm SHA256
  Get-FileHash .\Moonfelt-v1.0.0-portable.zip -Algorithm SHA256
  Get-Content .\SHA256SUMS.txt
  ```
- **Missing Visual C++ runtime (`VCRUNTIME140.dll` / `MSVCP140.dll`):** On minimal Windows installs or Windows Sandbox, download and install Microsoft's official [Visual C++ Redistributable x64 (2015–2022)](https://aka.ms/vs/17/release/vc_redist.x64.exe).

---

## Keybinds

| Key / Input | Action |
| --- | --- |
| `Space` | Reveal next card / skip deal animation |
| `R` | Reshuffle and start a new reading |
| `Esc` | Return to menu (or close Credits overlay / confirm exit) |
| `F11` | Toggle fullscreen |
| `Mouse Wheel` / `↑` `↓` / `PgUp` `PgDn` | Scroll card table vertically |

---

## Building from Source

**Prerequisites:** Windows 10/11 (x64), [Flutter SDK](https://docs.flutter.dev/install) with Windows desktop tooling (Visual Studio C++ Desktop workload), and [Inno Setup 7](https://jrsoftware.org/isinfo.php) (optional, for compiling the installer).

```powershell
git clone https://github.com/NabilDikaF/Tarrot-Flutter-App-Desktop.git
cd Tarrot-Flutter-App-Desktop
flutter pub get
flutter analyze
flutter test
dart run tool/validate_meanings.dart --require-reversed
flutter build windows --release
```

To compile the Windows installer (outputs to `dist/`):
```powershell
& "$env:LOCALAPPDATA\Programs\Inno Setup 7\ISCC.exe" .\installer\moonfelt.iss
```

---

## Credits & Asset Attributions

- **Tarot Card Artwork:** *78 Tarot Cards* by **Ashley L.** ([Figma Community](https://www.figma.com/file/yQeAoM73OwapusySMBjkuw)) — **CC BY 4.0** (resized to 720×1230 WebP and renamed by card ID).
- **Fonts:** *Cinzel* & *Plus Jakarta Sans* — **SIL Open Font License 1.1** (`assets/fonts/OFL-Cinzel.txt`, `assets/fonts/OFL-PlusJakartaSans.txt`, also viewable in-app via *Setting -> Kredit -> Lisensi sumber terbuka*).
- **Sound Effects:** Freesound contributors **VKProduktion** (`#217503`, CC0 1.0), **Splashdust** (`#84322`, CC0 1.0), **themfish** (`#45812`, CC BY 4.0), and **F.M.Audio** (`#564183`, CC BY 4.0), edited for Moonfelt.
- **Custom Generated Visuals:** Card back (`back.webp`), velvet table texture (`table.webp`), and app icon (`app_icon.ico`).

Full licensing details, modification notes, and source URLs are maintained in [`ASSETS.md`](ASSETS.md).

---

## License & Transparency

- **Source Code:** Licensed under the [MIT License](LICENSE) (`© 2026 NabilDikaF`). The MIT License applies **to source code only**; third-party and generated visual, font, and audio assets carry their own respective licenses listed in [`ASSETS.md`](ASSETS.md).
- **AI Tooling Disclosure:** This project was built with the assistance of an AI coding agent, and the card back (`assets/cards/back.webp`), table texture (`assets/table/table.webp`), and app icon (`windows/runner/resources/app_icon.ico`) images were generated by the author using Google Gemini.
