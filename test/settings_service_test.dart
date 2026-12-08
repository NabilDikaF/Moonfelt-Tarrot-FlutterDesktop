import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/services/settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsService', () {
    test('returns defaults when storage is empty', () async {
      SharedPreferences.setMockInitialValues({});
      final service = SettingsService();

      final settings = await service.load();

      expect(settings.showMeaning, isFalse);
      expect(settings.cardCount, 7);
      expect(settings.language, 'id');
      expect(settings.showCardName, isTrue);
      expect(settings.allowReversed, isFalse);
      expect(settings.cleanMode, isFalse);
      expect(settings.cleanModeDelaySec, 5);
      expect(settings.sfxEnabled, isTrue);
      expect(settings.sfxVolume, 0.5);
    });

    test('persists and reloads valid settings', () async {
      SharedPreferences.setMockInitialValues({});
      final service = SettingsService();

      await service.save(
        const AppSettings(
          showMeaning: true,
          cardCount: 3,
          language: 'en',
          showCardName: false,
          allowReversed: true,
          cleanMode: true,
          cleanModeDelaySec: 12,
          sfxEnabled: false,
          sfxVolume: 0.8,
        ),
      );

      final reloaded = await service.load();

      expect(reloaded.showMeaning, isTrue);
      expect(reloaded.cardCount, 3);
      expect(reloaded.language, 'en');
      expect(reloaded.showCardName, isFalse);
      expect(reloaded.allowReversed, isTrue);
      expect(reloaded.cleanMode, isTrue);
      expect(reloaded.cleanModeDelaySec, 12);
      expect(reloaded.sfxEnabled, isFalse);
      expect(reloaded.sfxVolume, 0.8);
    });

    test('falls back to defaults when stored types are corrupted', () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.keyShowMeaning: 'bukan_bool',
        SettingsService.keyCardCount: 'tujuh',
        SettingsService.keyLanguage: 123,
        SettingsService.keyShowCardName: 123,
        SettingsService.keyAllowReversed: 'ya',
        SettingsService.keyCleanMode: 'ya',
        SettingsService.keyCleanModeDelaySec: 'lima',
        SettingsService.keySfxEnabled: 'nyala',
        SettingsService.keySfxVolume: 'keras',
      });
      final service = SettingsService();

      final settings = await service.load();

      expect(settings.showMeaning, isFalse);
      expect(settings.cardCount, 7);
      expect(settings.language, 'id');
      expect(settings.showCardName, isTrue);
      expect(settings.allowReversed, isFalse);
      expect(settings.cleanMode, isFalse);
      expect(settings.cleanModeDelaySec, 5);
      expect(settings.sfxEnabled, isTrue);
      expect(settings.sfxVolume, 0.5);
    });

    test('falls back to default cardCount and cleanModeDelaySec when out of range', () async {
      for (final invalid in [0, -1, 8, 99]) {
        SharedPreferences.setMockInitialValues({
          SettingsService.keyCardCount: invalid,
        });
        final service = SettingsService();
        final settings = await service.load();
        expect(settings.cardCount, 7, reason: 'Failed for invalid=$invalid');
      }
      for (final invalidDelay in [-5, 0, 1, 31, 99]) {
        SharedPreferences.setMockInitialValues({
          SettingsService.keyCleanModeDelaySec: invalidDelay,
        });
        final service = SettingsService();
        final settings = await service.load();
        expect(
          settings.cleanModeDelaySec,
          5,
          reason: 'Failed for invalidDelay=$invalidDelay',
        );
      }
      for (final invalidVol in [-0.1, 1.2, double.nan, double.infinity]) {
        SharedPreferences.setMockInitialValues({
          SettingsService.keySfxVolume: invalidVol,
        });
        final service = SettingsService();
        final settings = await service.load();
        expect(
          settings.sfxVolume,
          0.5,
          reason: 'Failed for invalidVol=$invalidVol',
        );
      }
      for (final invalidLang in ['jp', 'ID', '', 'fr']) {
        SharedPreferences.setMockInitialValues({
          SettingsService.keyLanguage: invalidLang,
        });
        final service = SettingsService();
        final settings = await service.load();
        expect(
          settings.language,
          'id',
          reason: 'Failed for invalidLang=$invalidLang',
        );
      }
    });

    test('falls back safely when storage backend throws', () async {
      final service = SettingsService(
        prefsFactory: () => Future.error(StateError('Disk error')),
      );

      final settings = await service.load();

      expect(settings, const AppSettings());
      // save juga tidak boleh melempar exception saat backend gagal.
      await service.save(settings);
    });
  });
}
