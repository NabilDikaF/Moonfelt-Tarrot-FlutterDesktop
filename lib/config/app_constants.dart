/// Konstanta aplikasi non-animasi: batas window, aturan deck, dan path aset.
abstract final class AppConstants {
  static const String appTitle = 'Arcana Table';

  static const int totalCards = 78;
  static const int minCardCount = 1;
  static const int maxCardCount = 7;
  static const int defaultCardCount = 7;
  static const String defaultLanguage = 'id';
  static const List<String> supportedLanguages = ['id', 'en'];
  static const bool defaultCleanMode = false;
  static const int defaultCleanModeDelaySec = 5;
  static const int minCleanModeDelaySec = 2;
  static const int maxCleanModeDelaySec = 30;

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

  static String meaningsAssetForLanguage(String language) =>
      language == 'en' ? meaningsEnAsset : meaningsIdAsset;

  static const Set<String> validSuits = {
    'major',
    'wands',
    'cups',
    'swords',
    'pentacles',
  };
}
