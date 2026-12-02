import '../config/app_constants.dart';

/// Pengaturan aplikasi dengan nilai default aman (arti default OFF).
class AppSettings {
  const AppSettings({
    this.showMeaning = false,
    this.cardCount = AppConstants.defaultCardCount,
    this.showCardName = true,
    this.cleanMode = AppConstants.defaultCleanMode,
    this.cleanModeDelaySec = AppConstants.defaultCleanModeDelaySec,
  });

  final bool showMeaning;
  final int cardCount;
  final bool showCardName;
  final bool cleanMode;
  final int cleanModeDelaySec;

  static int clampCardCount(int count) {
    if (count < AppConstants.minCardCount) return AppConstants.minCardCount;
    if (count > AppConstants.maxCardCount) return AppConstants.maxCardCount;
    return count;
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
    bool? showCardName,
    bool? cleanMode,
    int? cleanModeDelaySec,
  }) {
    return AppSettings(
      showMeaning: showMeaning ?? this.showMeaning,
      cardCount: clampCardCount(cardCount ?? this.cardCount),
      showCardName: showCardName ?? this.showCardName,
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
          showCardName == other.showCardName &&
          cleanMode == other.cleanMode &&
          cleanModeDelaySec == other.cleanModeDelaySec;

  @override
  int get hashCode => Object.hash(
        showMeaning,
        cardCount,
        showCardName,
        cleanMode,
        cleanModeDelaySec,
      );
}
