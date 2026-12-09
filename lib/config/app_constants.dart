/// Konstanta aplikasi non-animasi: batas window, aturan deck, dan path aset.
abstract final class AppConstants {
  static const String appTitle = 'Moonfelt';

  static const int totalCards = 78;
  static const int minCardCount = 1;
  static const int maxCardCount = 7;
  static const int defaultCardCount = 7;
  static const String defaultLanguage = 'id';
  static const List<String> supportedLanguages = ['id', 'en'];
  static const bool defaultAllowReversed = false;
  static const bool defaultCleanMode = false;
  static const int defaultCleanModeDelaySec = 5;
  static const int minCleanModeDelaySec = 2;
  static const int maxCleanModeDelaySec = 30;
  static const bool defaultSfxEnabled = true;
  static const double defaultSfxVolume = 0.5;
  static const double minSfxVolume = 0.0;
  static const double maxSfxVolume = 1.0;

  static const double minWindowWidth = 1280.0;
  static const double minWindowHeight = 720.0;
  static const double initialWindowWidth = 1280.0;
  static const double initialWindowHeight = 720.0;
  static const double minWindowAspectRatio = 16.0 / 10.0;
  static const double maxWindowAspectRatio = 16.0 / 9.0;

  static const int gridMinColumns = 10;
  static const int gridMaxColumns = 13;
  static const int gridTargetColumns = 13;
  static const double cardAspectRatio = 720.0 / 1230.0;

  static const String cardsJsonAsset = 'assets/data/cards.json';
  static const String meaningsIdAsset = 'assets/data/meanings_id.json';
  static const String meaningsEnAsset = 'assets/data/meanings_en.json';
  static const String cardBackAsset = 'assets/cards/back.webp';
  static const String tableBackgroundAsset = 'assets/table/table.webp';
  static const String cinzelLicenseAsset = 'assets/fonts/OFL-Cinzel.txt';
  static const String plusJakartaSansLicenseAsset =
      'assets/fonts/OFL-PlusJakartaSans.txt';
  static const String appLicenseLegalese =
      '© 2026 NabilDikaF — Kode sumber berlisensi MIT; lisensi aset lihat panel Kredit dan ASSETS.md.';

  // `audioplayers` `AssetSource` otomatis menambahkan awalan `assets/`.
  static const String shuffleSfxAsset = 'audio/shuffle.wav';
  static const String dealSfxAsset = 'audio/deal.wav';
  static const String flipSfxAsset = 'audio/flip.wav';
  static const String pickSfxAsset = 'audio/pick.wav';
  static const String clickSfxAsset = 'audio/click.wav';

  static const String assetCreditsText =
      "Desain kartu tarot: '78 Tarot Cards' oleh Ashley L. "
      '(https://www.figma.com/file/yQeAoM73OwapusySMBjkuw), berlisensi CC BY 4.0 '
      '(https://creativecommons.org/licenses/by/4.0/). Karya asli diadaptasi: '
      'diubah ukurannya menjadi 720x1230 piksel, dikonversi ke format WebP, dan '
      'diberi nama sesuai ID kartu. Aplikasi ini tidak dibuat atau didukung oleh '
      'pembuat karya asli. Font: Cinzel dan Plus Jakarta Sans (SIL OFL 1.1).'
      ' Suara sebar: \'deal-card\' oleh themfish (Freesound #45812, '
      'https://freesound.org/people/themfish/sounds/45812/) — lisensi: CC BY 4.0 '
      '(https://creativecommons.org/licenses/by/4.0/); difilter, dipotong, variasi tempo, digabung, dinormalisasi. '
      'Suara tombol: \'Banging Hands on Bottom of Wardrobe Slowly\' oleh F.M.Audio '
      '(Freesound #564183, https://freesound.org/people/F.M.Audio/sounds/564183/) '
      '— lisensi: CC BY 4.0; difilter, dipotong, dipercepat, dinormalisasi. '
      'Suara CC0: \'Shuffling cards (riffle) 03\' oleh VKProduktion (#217503) & '
      '\'flipCard\' oleh Splashdust (#84322) — dipotong, digabung, dinormalisasi.'
      ' Punggung kartu, tekstur meja, dan ikon dibuat dengan bantuan AI (Google Gemini).';

  static const List<({String label, String text, String? url})>
  assetCreditsEntries = [
    (
      label: 'Desain kartu',
      text: "'78 Tarot Cards' oleh Ashley L.",
      url: null,
    ),
    (
      label: 'Sumber',
      text: '',
      url: 'https://www.figma.com/file/yQeAoM73OwapusySMBjkuw',
    ),
    (
      label: 'Lisensi',
      text: 'CC BY 4.0',
      url: 'https://creativecommons.org/licenses/by/4.0/',
    ),
    (
      label: 'Perubahan',
      text:
          'Karya asli diadaptasi: diubah ukurannya menjadi 720x1230 piksel, '
          'dikonversi ke format WebP, dan diberi nama sesuai ID kartu.',
      url: null,
    ),
    (
      label: 'Catatan',
      text: 'Aplikasi ini tidak dibuat atau didukung oleh pembuat karya asli.',
      url: null,
    ),
    (
      label: 'Font',
      text: 'Cinzel dan Plus Jakarta Sans (SIL OFL 1.1).',
      url: null,
    ),
    (
      label: 'Suara sebar',
      text:
          "'deal-card' oleh themfish (Freesound #45812) — lisensi: CC BY 4.0 "
          '(https://creativecommons.org/licenses/by/4.0/). Perubahan: downmix mono 48 kHz, difilter (high-pass 100 Hz), '
          'dipotong (20 cuplikan), variasi tempo 0.94–1.07x, digabung (2850 ms), '
          'dan dinormalisasi.',
      url: 'https://freesound.org/people/themfish/sounds/45812/',
    ),
    (
      label: 'Suara tombol',
      text:
          "'Banging Hands on Bottom of Wardrobe Slowly' oleh F.M.Audio "
          '(Freesound #564183) — lisensi: CC BY 4.0. Perubahan: downsample 48 kHz '
          '16-bit mono, difilter (high-pass 180 Hz), dipotong, dipercepat 1.35x '
          '(75 ms), dan dinormalisasi.',
      url: 'https://freesound.org/people/F.M.Audio/sounds/564183/',
    ),
    (
      label: 'Suara CC0',
      text:
          "'Shuffling cards (riffle) 03' oleh VKProduktion (Freesound #217503) & "
          "'flipCard' oleh Splashdust (Freesound #84322) — CC0 1.0 "
          '(dipotong, digabung, dan dinormalisasi).',
      url: null,
    ),
    (
      label: 'Aset AI',
      text:
          'Punggung kartu, tekstur meja, dan ikon dibuat dengan bantuan AI '
          '(Google Gemini).',
      url: null,
    ),
  ];

  static String meaningsAssetForLanguage(String language) =>
      language == 'en' ? meaningsEnAsset : meaningsIdAsset;

  static String reversedLabelForLanguage(String language) =>
      language == 'en' ? 'Reversed' : 'Terbalik';

  static const Set<String> validSuits = {
    'major',
    'wands',
    'cups',
    'swords',
    'pentacles',
  };
}
