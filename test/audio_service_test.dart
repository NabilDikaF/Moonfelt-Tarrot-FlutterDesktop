import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/services/audio_service.dart';

class _FakeSfxBackend implements SfxPlayerBackend {
  final List<({String assetPath, double volume})> played = [];
  int stopCalls = 0;
  int disposeCalls = 0;
  bool shouldThrow = false;

  @override
  Future<void> playAsset(String assetPath, double volume) async {
    if (shouldThrow) {
      throw StateError('Simulated audio error');
    }
    played.add((assetPath: assetPath, volume: volume));
  }

  @override
  Future<void> stop() async {
    if (shouldThrow) {
      throw StateError('Simulated stop error');
    }
    stopCalls++;
  }

  @override
  Future<void> dispose() async {
    if (shouldThrow) {
      throw StateError('Simulated dispose error');
    }
    disposeCalls++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AudioService', () {
    test('does nothing when disabled or volume is zero', () async {
      final backend = _FakeSfxBackend();
      final service = AudioService(backend: backend);

      await service.playShuffle(enabled: false, volume: 0.8);
      await service.playDeal(enabled: false, volume: 0.8);
      await service.playFlip(enabled: false, volume: 0.8);
      await service.playPick(enabled: false, volume: 0.8);
      await service.playClick(enabled: false, volume: 0.8);
      await service.playShuffle(enabled: true, volume: 0.0);
      await service.playDeal(enabled: true, volume: -0.5);
      await service.playFlip(enabled: true, volume: 0.0);
      await service.playPick(enabled: true, volume: 0.0);
      await service.playClick(enabled: true, volume: -0.1);

      expect(backend.played, isEmpty);
    });

    test('plays shuffle, deal, flip, pick, and click assets with clamped volume', () async {
      final backend = _FakeSfxBackend();
      final service = AudioService(backend: backend);

      await service.playShuffle(enabled: true, volume: 0.75);
      await service.playDeal(enabled: true, volume: 1.5);
      await service.playFlip(enabled: true, volume: double.nan);
      await service.playPick(enabled: true, volume: 0.4);
      await service.playClick(enabled: true, volume: 0.9);

      expect(backend.played.length, 5);
      expect(backend.played[0].assetPath, AppConstants.shuffleSfxAsset);
      expect(backend.played[0].volume, 0.75);
      expect(backend.played[1].assetPath, AppConstants.dealSfxAsset);
      expect(backend.played[1].volume, 1.0);
      expect(backend.played[2].assetPath, AppConstants.flipSfxAsset);
      expect(backend.played[2].volume, AppConstants.defaultSfxVolume);
      expect(backend.played[3].assetPath, AppConstants.pickSfxAsset);
      expect(backend.played[3].volume, 0.4);
      expect(backend.played[4].assetPath, AppConstants.clickSfxAsset);
      expect(backend.played[4].volume, 0.9);
    });

    test('delegates stop and dispose safely', () async {
      final backend = _FakeSfxBackend();
      final service = AudioService(backend: backend);

      await service.stop();
      await service.dispose();

      expect(backend.stopCalls, 1);
      expect(backend.disposeCalls, 1);
    });

    test('swallows backend errors without throwing', () async {
      final backend = _FakeSfxBackend()..shouldThrow = true;
      final service = AudioService(backend: backend);

      await service.playShuffle(enabled: true, volume: 0.5);
      await service.playDeal(enabled: true, volume: 0.5);
      await service.playFlip(enabled: true, volume: 0.5);
      await service.playPick(enabled: true, volume: 0.5);
      await service.playClick(enabled: true, volume: 0.5);
      await service.stop();
      await service.dispose();
    });
  });

  group('TableScreen Audio Integration', () {
    testWidgets(
      'triggers shuffle, deal, stop on skip, and single flip SFX on reveal',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final backend = _FakeSfxBackend();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialSettingsProvider.overrideWithValue(
                const AppSettings(
                  sfxEnabled: true,
                  sfxVolume: 0.6,
                  cardCount: 1,
                ),
              ),
              deckLoadProvider.overrideWith(
                (_) async =>
                    CardLoadResult(cards: CardRepository.buildFallbackDeck()),
              ),
              audioServiceProvider.overrideWithValue(
                AudioService(backend: backend),
              ),
            ],
            child: const ArcanaTableApp(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();

        expect(
          backend.played.where((e) => e.assetPath == AppConstants.clickSfxAsset),
          hasLength(2),
        );
        expect(
          backend.played.where((e) => e.assetPath == AppConstants.shuffleSfxAsset),
          hasLength(1),
        );

        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();

        expect(
          backend.played.where((e) => e.assetPath == AppConstants.dealSfxAsset),
          hasLength(1),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(backend.stopCalls, greaterThanOrEqualTo(1));

        await tester.tap(find.text('Pilih Acak'));
        await tester.pump();
        expect(
          backend.played.where((e) => e.assetPath == AppConstants.pickSfxAsset),
          hasLength(1),
        );
        await tester.pump(AnimationConfig.flightDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(AnimationConfig.focusDuration);
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          backend.played.where((e) => e.assetPath == AppConstants.flipSfxAsset),
          isEmpty,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        final flips = backend.played
            .where((e) => e.assetPath == AppConstants.flipSfxAsset)
            .toList();
        expect(flips, hasLength(1));
        expect(flips.single.volume, 0.6);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(
          backend.played.where((e) => e.assetPath == AppConstants.flipSfxAsset),
          hasLength(1),
        );
      },
    );
  });
}
