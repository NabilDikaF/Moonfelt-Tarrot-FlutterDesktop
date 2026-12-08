import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/services/audio_service.dart';
import 'package:arcana_table/widgets/app_toggle.dart';
import 'package:arcana_table/widgets/meaning_toggle_button.dart';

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
      final longBackend = _FakeSfxBackend();
      final shortBackend = _FakeSfxBackend();
      final service = AudioService(
        longBackend: longBackend,
        shortBackend: shortBackend,
      );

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

      expect(longBackend.played, isEmpty);
      expect(shortBackend.played, isEmpty);
    });

    test('routes long and short SFX to separate players without interrupting long audio', () async {
      final longBackend = _FakeSfxBackend();
      final shortBackend = _FakeSfxBackend();
      final service = AudioService(
        longBackend: longBackend,
        shortBackend: shortBackend,
      );

      await service.playShuffle(enabled: true, volume: 0.75);
      await service.playClick(enabled: true, volume: 0.9);
      await service.playDeal(enabled: true, volume: 1.5);
      await service.playPick(enabled: true, volume: 0.4);
      await service.playFlip(enabled: true, volume: double.nan);

      expect(longBackend.played.length, 2);
      expect(longBackend.played[0].assetPath, AppConstants.shuffleSfxAsset);
      expect(longBackend.played[0].volume, 0.75);
      expect(longBackend.played[1].assetPath, AppConstants.dealSfxAsset);
      expect(longBackend.played[1].volume, 1.0);
      expect(longBackend.stopCalls, 0);

      expect(shortBackend.played.length, 3);
      expect(shortBackend.played[0].assetPath, AppConstants.clickSfxAsset);
      expect(shortBackend.played[0].volume, 0.9);
      expect(shortBackend.played[1].assetPath, AppConstants.pickSfxAsset);
      expect(shortBackend.played[1].volume, 0.4);
      expect(shortBackend.played[2].assetPath, AppConstants.flipSfxAsset);
      expect(shortBackend.played[2].volume, AppConstants.defaultSfxVolume);
    });

    test('stops and disposes both players independently even if long player throws', () async {
      final longBackend = _FakeSfxBackend()..shouldThrow = true;
      final shortBackend = _FakeSfxBackend();
      final service = AudioService(
        longBackend: longBackend,
        shortBackend: shortBackend,
      );

      await service.playShuffle(enabled: true, volume: 0.5);
      await service.playDeal(enabled: true, volume: 0.5);
      await service.playFlip(enabled: true, volume: 0.5);
      await service.playPick(enabled: true, volume: 0.5);
      await service.playClick(enabled: true, volume: 0.5);
      await service.stop();
      await service.dispose();

      expect(shortBackend.played.length, 3);
      expect(shortBackend.stopCalls, 1);
      expect(shortBackend.disposeCalls, 1);
    });

    test('uses ReleaseMode.stop (never loop), defaults SFX ON at 50%, and triggers nothing on init', () {
      final longBackend = _FakeSfxBackend();
      final shortBackend = _FakeSfxBackend();
      AudioService(longBackend: longBackend, shortBackend: shortBackend);

      expect(AudioService.playerReleaseMode, ReleaseMode.stop);
      expect(AudioService.playerReleaseMode, isNot(ReleaseMode.loop));
      expect(AppConstants.defaultSfxEnabled, isTrue);
      expect(AppConstants.defaultSfxVolume, 0.5);
      expect(const AppSettings().sfxEnabled, isTrue);
      expect(const AppSettings().sfxVolume, 0.5);
      expect(longBackend.played, isEmpty);
      expect(shortBackend.played, isEmpty);
    });
  });

  group('TableScreen Audio Integration', () {
    testWidgets(
      'keeps long shuffle/deal uninterrupted by UI clicks and stops on skip, reshuffle, and exit',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final longBackend = _FakeSfxBackend();
        final shortBackend = _FakeSfxBackend();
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
                AudioService(
                  longBackend: longBackend,
                  shortBackend: shortBackend,
                ),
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
          shortBackend.played.where((e) => e.assetPath == AppConstants.clickSfxAsset),
          hasLength(2),
        );
        expect(
          longBackend.played.where((e) => e.assetPath == AppConstants.shuffleSfxAsset),
          hasLength(1),
        );
        expect(longBackend.stopCalls, 0);

        // Klik UI di tengah animasi kocok tidak boleh menghentikan shuffle.
        await tester.tap(find.byType(MeaningToggleButton));
        await tester.pump();
        expect(
          shortBackend.played.where((e) => e.assetPath == AppConstants.clickSfxAsset),
          hasLength(3),
        );
        expect(longBackend.stopCalls, 0);

        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();

        expect(
          longBackend.played.where((e) => e.assetPath == AppConstants.dealSfxAsset),
          hasLength(1),
        );

        // Klik UI di tengah animasi sebar tidak boleh menghentikan deal.
        await tester.tap(find.byType(MeaningToggleButton));
        await tester.pump();
        expect(
          shortBackend.played.where((e) => e.assetPath == AppConstants.clickSfxAsset),
          hasLength(4),
        );
        expect(longBackend.stopCalls, 0);

        // Space untuk skip sebar -> hentikan deal.
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(longBackend.stopCalls, 1);

        await tester.tap(find.text('Pilih Acak'));
        await tester.pump();
        expect(
          shortBackend.played.where((e) => e.assetPath == AppConstants.pickSfxAsset),
          hasLength(1),
        );
        await tester.pump(AnimationConfig.flightDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(AnimationConfig.focusDuration);
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          shortBackend.played.where((e) => e.assetPath == AppConstants.flipSfxAsset),
          isEmpty,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        final flips = shortBackend.played
            .where((e) => e.assetPath == AppConstants.flipSfxAsset)
            .toList();
        expect(flips, hasLength(1));
        expect(flips.single.volume, 0.6);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(
          shortBackend.played.where((e) => e.assetPath == AppConstants.flipSfxAsset),
          hasLength(1),
        );

        // R untuk kocok ulang -> hentikan pemutar lalu putar shuffle lagi.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
        await tester.pump();
        await tester.pump();
        expect(longBackend.stopCalls, 2);
        expect(
          longBackend.played.where((e) => e.assetPath == AppConstants.shuffleSfxAsset),
          hasLength(2),
        );

        // Esc mid-shuffle (0 kartu terpilih -> langsung keluar) -> _exitToMenuNow + dispose.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(longBackend.stopCalls, 4);
      },
    );

    testWidgets(
      'plays nothing on startup with default SFX ON, respects switch OFF, and follows volume slider',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final longBackend = _FakeSfxBackend();
        final shortBackend = _FakeSfxBackend();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              deckLoadProvider.overrideWith(
                (_) async =>
                    CardLoadResult(cards: CardRepository.buildFallbackDeck()),
              ),
              audioServiceProvider.overrideWithValue(
                AudioService(
                  longBackend: longBackend,
                  shortBackend: shortBackend,
                ),
              ),
            ],
            child: const ArcanaTableApp(),
          ),
        );
        // Biarkan frame idle berjalan di menu utama: tidak boleh ada autoplay.
        await tester.pump(const Duration(milliseconds: 500));
        expect(longBackend.played, isEmpty);
        expect(shortBackend.played, isEmpty);

        // Klik Setting -> memutar 1 klik pada volume default 0.5.
        await tester.tap(find.text('Setting'));
        await tester.pumpAndSettle();
        expect(shortBackend.played, hasLength(1));
        expect(shortBackend.played.single.volume, 0.5);

        // Naikkan volume lewat slider -> klik berikutnya memakai volume baru.
        final sliderFinder = find.byKey(const Key('sfx_volume_slider'));
        await tester.ensureVisible(sliderFinder);
        await tester.pump();
        final slider = tester.widget<Slider>(sliderFinder);
        slider.onChanged?.call(0.8);
        await tester.pump();

        // Matikan sakelar Efek Suara (index ke-4) -> memanggil stop dan tidak memutar klik.
        final sfxToggle = find.byType(AppToggle).at(4);
        await tester.ensureVisible(sfxToggle);
        await tester.tap(sfxToggle);
        await tester.pumpAndSettle();
        expect(longBackend.stopCalls, 1);
        expect(shortBackend.stopCalls, 1);
        expect(shortBackend.played, hasLength(1));

        // Nyalakan kembali sakelar Efek Suara -> memutar klik pada volume 0.8.
        await tester.tap(sfxToggle);
        await tester.pumpAndSettle();
        expect(shortBackend.played, hasLength(2));
        expect(shortBackend.played.last.volume, 0.8);
      },
    );
  });
}
