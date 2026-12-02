import '../config/app_constants.dart';

/// Pengaturan aplikasi v0.1 dengan nilai default aman (arti default OFF).
class AppSettings {
  const AppSettings({
    this.showMeaning = false,
    this.cardCount = AppConstants.defaultCardCount,
    this.showCardName = true,
  });

  final bool showMeaning;
  final int cardCount;
  final bool showCardName;

  static int clampCardCount(int count) {
    if (count < AppConstants.minCardCount) return AppConstants.minCardCount;
    if (count > AppConstants.maxCardCount) return AppConstants.maxCardCount;
    return count;
  }

  AppSettings copyWith({
    bool? showMeaning,
    int? cardCount,
    bool? showCardName,
  }) {
    return AppSettings(
      showMeaning: showMeaning ?? this.showMeaning,
      cardCount: clampCardCount(cardCount ?? this.cardCount),
      showCardName: showCardName ?? this.showCardName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          runtimeType == other.runtimeType &&
          showMeaning == other.showMeaning &&
          cardCount == other.cardCount &&
          showCardName == other.showCardName;

  @override
  int get hashCode => Object.hash(showMeaning, cardCount, showCardName);
}
