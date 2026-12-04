import '../config/app_constants.dart';

/// Pengaturan aplikasi dengan nilai default aman (arti default OFF).
class AppSettings {
  const AppSettings({
    this.showMeaning = false,
    this.cardCount = AppConstants.defaultCardCount,
    this.language = AppConstants.defaultLanguage,
    this.showCardName = true,
    this.allowReversed = AppConstants.defaultAllowReversed,
    this.cleanMode = AppConstants.defaultCleanMode,
    this.cleanModeDelaySec = AppConstants.defaultCleanModeDelaySec,
  });

  final bool showMeaning;
  final int cardCount;
  final String language;
  final bool showCardName;
  final bool allowReversed;
  final bool cleanMode;
  final int cleanModeDelaySec;

  static int clampCardCount(int count) {
    if (count < AppConstants.minCardCount) return AppConstants.minCardCount;
    if (count > AppConstants.maxCardCount) return AppConstants.maxCardCount;
    return count;
  }

  static String normalizeLanguage(String value) {
    if (AppConstants.supportedLanguages.contains(value)) {
      return value;
    }
    return AppConstants.defaultLanguage;
  }

  static int clampCleanModeDelaySec(int seconds) {
    if (seconds < AppConstants.minCleanModeDelaySec) {
      return AppConstants.minCleanModeDelaySec;
    }
    if (seconds > AppConstants.maxCleanModeDelaySec) {
      return AppConstants.maxCleanModeDelaySec;
    }
    return seconds;
  }

  AppSettings copyWith({
    bool? showMeaning,
    int? cardCount,
    String? language,
    bool? showCardName,
    bool? allowReversed,
    bool? cleanMode,
    int? cleanModeDelaySec,
  }) {
    return AppSettings(
      showMeaning: showMeaning ?? this.showMeaning,
      cardCount: clampCardCount(cardCount ?? this.cardCount),
      language: normalizeLanguage(language ?? this.language),
      showCardName: showCardName ?? this.showCardName,
      allowReversed: allowReversed ?? this.allowReversed,
      cleanMode: cleanMode ?? this.cleanMode,
      cleanModeDelaySec: clampCleanModeDelaySec(
        cleanModeDelaySec ?? this.cleanModeDelaySec,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          runtimeType == other.runtimeType &&
          showMeaning == other.showMeaning &&
          cardCount == other.cardCount &&
          language == other.language &&
          showCardName == other.showCardName &&
          allowReversed == other.allowReversed &&
          cleanMode == other.cleanMode &&
          cleanModeDelaySec == other.cleanModeDelaySec;

  @override
  int get hashCode => Object.hash(
        showMeaning,
        cardCount,
        language,
        showCardName,
        allowReversed,
        cleanMode,
        cleanModeDelaySec,
      );
}
