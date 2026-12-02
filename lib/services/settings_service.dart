import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_constants.dart';
import '../models/app_settings.dart';

/// Membungkus penyimpanan setting lokal (`shared_preferences`) dengan fallback aman
/// terhadap tipe data rusak atau nilai di luar rentang.
class SettingsService {
  SettingsService({Future<SharedPreferences> Function()? prefsFactory})
    : _prefsFactory = prefsFactory ?? SharedPreferences.getInstance;

  static const String keyShowMeaning = 'showMeaning';
  static const String keyCardCount = 'cardCount';
  static const String keyShowCardName = 'showCardName';

  final Future<SharedPreferences> Function() _prefsFactory;

  Future<AppSettings> load() async {
    try {
      final prefs = await _prefsFactory();
      final rawShowMeaning = prefs.get(keyShowMeaning);
      final rawCardCount = prefs.get(keyCardCount);
      final rawShowCardName = prefs.get(keyShowCardName);

      final showMeaning = rawShowMeaning is bool ? rawShowMeaning : false;
      final cardCount = rawCardCount is int &&
              rawCardCount >= AppConstants.minCardCount &&
              rawCardCount <= AppConstants.maxCardCount
          ? rawCardCount
          : AppConstants.defaultCardCount;
      final showCardName = rawShowCardName is bool ? rawShowCardName : true;

      return AppSettings(
        showMeaning: showMeaning,
        cardCount: cardCount,
        showCardName: showCardName,
      );
    } catch (error) {
      debugPrint('SettingsService load fallback to defaults: $error');
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) async {
    try {
      final prefs = await _prefsFactory();
      await prefs.setBool(keyShowMeaning, settings.showMeaning);
      await prefs.setInt(
        keyCardCount,
        AppSettings.clampCardCount(settings.cardCount),
      );
      await prefs.setBool(keyShowCardName, settings.showCardName);
    } catch (error) {
      debugPrint('SettingsService save warning: $error');
    }
  }
}
