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
      expect(settings.showCardName, isTrue);
    });

    test('persists and reloads valid settings', () async {
      SharedPreferences.setMockInitialValues({});
      final service = SettingsService();

      await service.save(
        const AppSettings(
          showMeaning: true,
          cardCount: 3,
          showCardName: false,
        ),
      );

      final reloaded = await service.load();

      expect(reloaded.showMeaning, isTrue);
      expect(reloaded.cardCount, 3);
      expect(reloaded.showCardName, isFalse);
    });

    test('falls back to defaults when stored types are corrupted', () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.keyShowMeaning: 'bukan_bool',
        SettingsService.keyCardCount: 'tujuh',
        SettingsService.keyShowCardName: 123,
      });
      final service = SettingsService();

      final settings = await service.load();

      expect(settings.showMeaning, isFalse);
      expect(settings.cardCount, 7);
      expect(settings.showCardName, isTrue);
    });

    test('falls back to default cardCount when stored value is out of range', () async {
      for (final invalid in [0, -1, 8, 99]) {
        SharedPreferences.setMockInitialValues({
          SettingsService.keyCardCount: invalid,
        });
        final service = SettingsService();
        final settings = await service.load();
        expect(settings.cardCount, 7, reason: 'Failed for invalid=$invalid');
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
