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
  static const String keyLanguage = 'language';
  static const String keyShowCardName = 'showCardName';
  static const String keyAllowReversed = 'allowReversed';
  static const String keyCleanMode = 'cleanMode';
  static const String keyCleanModeDelaySec = 'cleanModeDelaySec';
  static const String keySfxEnabled = 'sfxEnabled';
  static const String keySfxVolume = 'sfxVolume';

  final Future<SharedPreferences> Function() _prefsFactory;

  Future<AppSettings> load() async {
    try {
      final prefs = await _prefsFactory();
      final rawShowMeaning = prefs.get(keyShowMeaning);
      final rawCardCount = prefs.get(keyCardCount);
      final rawLanguage = prefs.get(keyLanguage);
      final rawShowCardName = prefs.get(keyShowCardName);
      final rawAllowReversed = prefs.get(keyAllowReversed);
      final rawCleanMode = prefs.get(keyCleanMode);
      final rawCleanDelay = prefs.get(keyCleanModeDelaySec);
      final rawSfxEnabled = prefs.get(keySfxEnabled);
      final rawSfxVolume = prefs.get(keySfxVolume);

      final showMeaning = rawShowMeaning is bool ? rawShowMeaning : false;
      final cardCount = rawCardCount is int &&
              rawCardCount >= AppConstants.minCardCount &&
              rawCardCount <= AppConstants.maxCardCount
          ? rawCardCount
          : AppConstants.defaultCardCount;
      final language = rawLanguage is String &&
              AppConstants.supportedLanguages.contains(rawLanguage)
          ? rawLanguage
          : AppConstants.defaultLanguage;
      final showCardName = rawShowCardName is bool ? rawShowCardName : true;
      final allowReversed = rawAllowReversed is bool
          ? rawAllowReversed
          : AppConstants.defaultAllowReversed;
      final cleanMode = rawCleanMode is bool
          ? rawCleanMode
          : AppConstants.defaultCleanMode;
      final cleanModeDelaySec = rawCleanDelay is int &&
              rawCleanDelay >= AppConstants.minCleanModeDelaySec &&
              rawCleanDelay <= AppConstants.maxCleanModeDelaySec
          ? rawCleanDelay
          : AppConstants.defaultCleanModeDelaySec;
      final sfxEnabled = rawSfxEnabled is bool
          ? rawSfxEnabled
          : AppConstants.defaultSfxEnabled;
      final sfxVolume = rawSfxVolume is num &&
              rawSfxVolume.toDouble().isFinite &&
              rawSfxVolume >= AppConstants.minSfxVolume &&
              rawSfxVolume <= AppConstants.maxSfxVolume
          ? rawSfxVolume.toDouble()
          : AppConstants.defaultSfxVolume;

      return AppSettings(
        showMeaning: showMeaning,
        cardCount: cardCount,
        language: language,
        showCardName: showCardName,
        allowReversed: allowReversed,
        cleanMode: cleanMode,
        cleanModeDelaySec: cleanModeDelaySec,
        sfxEnabled: sfxEnabled,
        sfxVolume: sfxVolume,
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
      await prefs.setString(
        keyLanguage,
        AppSettings.normalizeLanguage(settings.language),
      );
      await prefs.setBool(keyShowCardName, settings.showCardName);
      await prefs.setBool(keyAllowReversed, settings.allowReversed);
      await prefs.setBool(keyCleanMode, settings.cleanMode);
      await prefs.setInt(
        keyCleanModeDelaySec,
        AppSettings.clampCleanModeDelaySec(settings.cleanModeDelaySec),
      );
      await prefs.setBool(keySfxEnabled, settings.sfxEnabled);
      await prefs.setDouble(
        keySfxVolume,
        AppSettings.clampSfxVolume(settings.sfxVolume),
      );
    } catch (error) {
      debugPrint('SettingsService save warning: $error');
    }
  }
}
