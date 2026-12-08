import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:moonfelt/app.dart';
import 'package:moonfelt/config/animation_config.dart';
import 'package:moonfelt/config/app_constants.dart';
import 'package:moonfelt/config/app_theme.dart';
import 'package:moonfelt/logic/card_repository.dart';
import 'package:moonfelt/logic/meaning_repository.dart';
import 'package:moonfelt/models/app_settings.dart';
import 'package:moonfelt/models/tarot_card.dart';
import 'package:moonfelt/providers/app_providers.dart';
import 'package:moonfelt/services/audio_service.dart';
import 'package:moonfelt/services/settings_service.dart';
import 'package:moonfelt/services/window_service.dart';
import 'package:moonfelt/widgets/meaning_panel.dart';
import 'package:moonfelt/widgets/table_backdrop.dart';
import 'package:moonfelt/widgets/tarot_card_view.dart';

class _CorruptImageAssetBundle extends CachingAssetBundle {
  _CorruptImageAssetBundle({required this.corruptAssetKey});

  final String corruptAssetKey;

  @override
  Future<ByteData> load(String key) async {
    if (key == corruptAssetKey) {
      return ByteData.sublistView(
        Uint8List.fromList(const [0xFF, 0xD8, 0x00, 0x01, 0x99]),
      );
    }
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object?>{
        corruptAssetKey: <Object>[
          <String, Object?>{'asset': corruptAssetKey},
        ],
      })!;
    }
    if (key == 'AssetManifest.json') {
      final jsonStr = jsonEncode({
        corruptAssetKey: [corruptAssetKey],
      });
      return ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonStr)));
    }
    return rootBundle.load(key);
  }
}

class _ThrowingAudioBackend implements SfxPlayerBackend {
  _ThrowingAudioBackend(this.errorFactory);

  final Object Function() errorFactory;

  @override
  Future<void> playAsset(String assetPath, double volume) async =>
      throw errorFactory();

  @override
  Future<void> stop() async => throw errorFactory();

  @override
  Future<void> dispose() async => throw errorFactory();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sampleCard = TarotCard(
    id: 'major_00',
    suit: 'major',
    number: 0,
    nameEn: 'The Fool',
    image: 'assets/cards/front/major_00.webp',
  );

  group('Resilience (4.2)', () {
    group('cards.json missing / corrupted / out-of-range', () {
      test('falls back to 78 cards with error message across failure modes', () async {
        // 1. Berkas hilang
        final missingRepo = CardRepository(
          loadAssetString: (_) async =>
              throw const FileSystemException('cards.json not found'),
        );
        final missingRes = await missingRepo.loadCards();
        expect(missingRes.isFallback, isTrue);
        expect(missingRes.errorMessage, isNotNull);
        expect(missingRes.cards.length, 78);

        // 2. UTF-8 rusak
        final badUtf8Repo = CardRepository(
          loadAssetString: (_) async => utf8.decode(const [0xFF, 0xFE, 0x80]),
        );
        final badUtf8Res = await badUtf8Repo.loadCards();
        expect(badUtf8Res.isFallback, isTrue);
        expect(badUtf8Res.errorMessage, isNotNull);
        expect(badUtf8Res.cards.length, 78);

        // 3. JSON terpotong
        final truncatedRepo = CardRepository(
          loadAssetString: (_) async => '[{"id":"major_00","suit":"major"',
        );
        final truncatedRes = await truncatedRepo.loadCards();
        expect(truncatedRes.isFallback, isTrue);
        expect(truncatedRes.cards.length, 78);

        // 4. Nilai di luar rentang (suit tidak sah / number -1 / number 99 / jumlah != 78)
        final rawValid = await File(AppConstants.cardsJsonAsset).readAsString();
        final listOutOfRange =
            (jsonDecode(rawValid) as List).cast<Map<String, dynamic>>();
        listOutOfRange[0] = {
          ...listOutOfRange[0],
          'number': 99,
        };
        final rangeRepo = CardRepository(
          loadAssetString: (_) async => jsonEncode(listOutOfRange),
        );
        final rangeRes = await rangeRepo.loadCards();
        expect(rangeRes.isFallback, isTrue);
        expect(rangeRes.errorMessage, contains('0..21'));
        expect(rangeRes.cards.length, 78);
      });

      testWidgets('MainMenuScreen displays clear warning banner on card fallback', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final fallbackCards = CardRepository.buildFallbackDeck();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              deckLoadProvider.overrideWith(
                (_) async => CardLoadResult(
                  cards: fallbackCards,
                  errorMessage: 'Gagal memuat data kartu (cards.json)',
                  isFallback: true,
                ),
              ),
            ],
            child: const MoonfeltApp(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.textContaining('Gagal memuat data kartu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });

    group('meanings_id.json & meanings_en.json missing / corrupted / out-of-range', () {
      for (final lang in const ['id', 'en']) {
        test('handles missing, corrupted UTF-8, truncated JSON, and bad types for $lang', () async {
          final missingRepo = MeaningRepository(
            loadAssetString: (_) async =>
                throw const FileSystemException('meanings missing'),
          );
          final missingRes = await missingRepo.loadMeanings(language: lang);
          expect(missingRes.isFallback, isTrue);
          expect(missingRes.errorMessage, isNotNull);
          expect(missingRes.displayNameFor(sampleCard), 'The Fool');

          final badUtf8Repo = MeaningRepository(
            loadAssetString: (_) async => utf8.decode(const [0xFF, 0xFE, 0x80]),
          );
          final badUtf8Res = await badUtf8Repo.loadMeanings(language: lang);
          expect(badUtf8Res.isFallback, isTrue);
          expect(badUtf8Res.errorMessage, isNotNull);

          final truncatedRepo = MeaningRepository(
            loadAssetString: (_) async => '{"language":"$lang","cards":{"major_00":',
          );
          final truncatedRes = await truncatedRepo.loadMeanings(language: lang);
          expect(truncatedRes.isFallback, isTrue);
          expect(truncatedRes.errorMessage, isNotNull);

          final badShapeRepo = MeaningRepository(
            loadAssetString: (_) async => jsonEncode({
              'language': lang,
              'cards': {
                'major_00': {'name': 'Fool', 'keywords': 42, 'upright': ''},
              },
            }),
          );
          final badShapeRes = await badShapeRepo.loadMeanings(language: lang);
          expect(badShapeRes.isFallback, isTrue);
          expect(badShapeRes.errorMessage, contains('major_00'));
        });
      }

      testWidgets('MeaningPanel displays calm fallback text when meaning is null', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(
              body: MeaningPanel(
                card: sampleCard,
                displayName: 'The Fool',
                cardPosition: 1,
                totalCards: 3,
                meaning: null,
              ),
            ),
          ),
        );

        expect(find.byKey(const Key('meaning_card_title')), findsOneWidget);
        expect(find.text('The Fool'), findsOneWidget);
        expect(
          find.text('Teks arti tidak tersedia untuk kartu ini.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    });

    group('images missing / corrupted (front, back.webp, table.webp)', () {
      setUp(() {
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
      });

      testWidgets('front card missing and corrupted image bytes render safe placeholder without crash', (
        tester,
      ) async {
        const missingFrontCard = TarotCard(
          id: 'major_99',
          suit: 'major',
          number: 0,
          nameEn: 'Missing Front',
          image: 'assets/cards/front/missing_card.webp',
        );

        await tester.pumpWidget(
          DefaultAssetBundle(
            bundle: _CorruptImageAssetBundle(
              corruptAssetKey: sampleCard.image,
            ),
            child: const MaterialApp(
              home: Scaffold(
                body: Row(
                  children: [
                    SizedBox(
                      width: 140,
                      child: TarotCardView(
                        card: missingFrontCard,
                        isFaceUp: true,
                      ),
                    ),
                    SizedBox(
                      width: 140,
                      child: TarotCardView(
                        card: sampleCard,
                        isFaceUp: true,
                        isReversed: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Missing Front'), findsOneWidget);
        expect(find.text('The Fool'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('back.webp missing and corrupted bytes render _BackPlaceholder safely', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  const SizedBox(
                    width: 140,
                    child: TarotCardView(
                      isFaceUp: false,
                      backImageProvider: AssetImage('assets/cards/missing_back.webp'),
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: TarotCardView(
                      isFaceUp: false,
                      backImageProvider: MemoryImage(
                        Uint8List.fromList(const [0x00, 0x01, 0x02, 0x03]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TarotCardView), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      });

      testWidgets('table.webp missing and corrupted bytes fall back cleanly to table gradient', (
        tester,
      ) async {
        await tester.pumpWidget(
          DefaultAssetBundle(
            bundle: _CorruptImageAssetBundle(
              corruptAssetKey: AppConstants.tableBackgroundAsset,
            ),
            child: const MaterialApp(
              home: Scaffold(
                body: Row(
                  children: [
                    Expanded(
                      child: TableBackdrop(
                        tableAssetPath: 'assets/table/missing_table.webp',
                        child: Text('Missing Table Safe'),
                      ),
                    ),
                    Expanded(
                      child: TableBackdrop(
                        tableAssetPath: AppConstants.tableBackgroundAsset,
                        child: Text('Corrupt Table Safe'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Missing Table Safe'), findsOneWidget);
        expect(find.text('Corrupt Table Safe'), findsOneWidget);
        final fallbackBoxes = tester.widgetList<DecoratedBox>(
          find.byType(DecoratedBox),
        );
        expect(
          fallbackBoxes.any(
            (b) => b.decoration == AppTheme.tableBackgroundDecoration,
          ),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      });
    });

    group('audio files missing / failing', () {
      test('all 5 WAV files exist on disk and AudioService absorbs missing/corrupt backend errors', () async {
        for (final asset in const [
          AppConstants.shuffleSfxAsset,
          AppConstants.dealSfxAsset,
          AppConstants.flipSfxAsset,
          AppConstants.pickSfxAsset,
          AppConstants.clickSfxAsset,
        ]) {
          expect(
            File('assets/$asset').existsSync(),
            isTrue,
            reason: 'Missing audio asset assets/$asset',
          );
        }

        final fsErrorService = AudioService(
          longBackend: _ThrowingAudioBackend(
            () => const FileSystemException('Missing audio file'),
          ),
          shortBackend: _ThrowingAudioBackend(
            () => PlatformException(code: 'audio_corrupt', message: 'Invalid WAV'),
          ),
        );

        await fsErrorService.playShuffle(enabled: true, volume: -1.0);
        await fsErrorService.playShuffle(enabled: true, volume: 0.5);
        await fsErrorService.playDeal(enabled: true, volume: 5.0);
        await fsErrorService.playFlip(enabled: true, volume: double.nan);
        await fsErrorService.playPick(enabled: true, volume: double.infinity);
        await fsErrorService.playClick(enabled: true, volume: 0.5);
        await fsErrorService.stop();
        await fsErrorService.dispose();
      });
    });

    group('shared_preferences.json corrupted / missing / out-of-range', () {
      test('falls back safely on corrupted UTF-8, truncated JSON, and out-of-range values', () async {
        // 1. UTF-8 rusak saat decode file JSON setting
        final badUtf8Service = SettingsService(
          prefsFactory: () async {
            utf8.decode(const [0xFF, 0xFE, 0x80]);
            throw StateError('Unreachable');
          },
        );
        expect(await badUtf8Service.load(), const AppSettings());
        await badUtf8Service.save(const AppSettings(cardCount: 3));

        // 2. JSON terpotong saat parse berkas setting
        final truncatedJsonService = SettingsService(
          prefsFactory: () async {
            jsonDecode('{"flutter.cardCount":');
            throw StateError('Unreachable');
          },
        );
        expect(await truncatedJsonService.load(), const AppSettings());
        await truncatedJsonService.save(const AppSettings(language: 'en'));

        // 3. Berkas gagal dibaca (FileSystemException)
        final fsErrorService = SettingsService(
          prefsFactory: () => Future.error(
            const FileSystemException('Corrupted shared_preferences.json'),
          ),
        );
        expect(await fsErrorService.load(), const AppSettings());
        await fsErrorService.save(const AppSettings());

        // 4. Tipe salah & nilai di luar rentang
        SharedPreferences.setMockInitialValues({
          SettingsService.keyCardCount: 999,
          SettingsService.keyCleanModeDelaySec: -50,
          SettingsService.keySfxVolume: 4.2,
          SettingsService.keyLanguage: 'zz',
          SettingsService.keyShowMeaning: 'yes',
        });
        final outOfRangeService = SettingsService();
        expect(await outOfRangeService.load(), const AppSettings());
      });
    });

    group('extreme window sizes and aspect clamping', () {
      test('clampWindowSize recovers cleanly from zero, negative, extreme aspect, and non-finite inputs', () {
        const extremes = [
          Size.zero,
          Size(-800, -600),
          Size(1, 1),
          Size(10000, 100),
          Size(100, 10000),
          Size(double.nan, double.infinity),
          Size(double.negativeInfinity, 0),
        ];

        for (final size in extremes) {
          final clamped = clampWindowSize(size);
          expect(clamped.width.isFinite, isTrue);
          expect(clamped.height.isFinite, isTrue);
          expect(clamped.width, greaterThanOrEqualTo(AppConstants.minWindowWidth));
          expect(clamped.height, greaterThanOrEqualTo(AppConstants.minWindowHeight));
          final ratio = clamped.width / clamped.height;
          expect(ratio, greaterThanOrEqualTo(AppConstants.minWindowAspectRatio - 0.002));
          expect(ratio, lessThanOrEqualTo(AppConstants.maxWindowAspectRatio + 0.002));
        }
      });

      for (final size in const [
        Size(1280, 720),
        Size(1280, 800),
        Size(1920, 1080),
        Size(2560, 1440),
      ]) {
        testWidgets(
          'all primary screens render without overflow or exception at ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            SharedPreferences.setMockInitialValues({});
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);

            final deck = CardLoadResult(cards: CardRepository.buildFallbackDeck());
            final container = ProviderContainer(
              overrides: [deckLoadProvider.overrideWith((_) async => deck)],
            );
            addTearDown(container.dispose);

            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: const MoonfeltApp(),
              ),
            );
            await tester.pump(const Duration(milliseconds: 120));
            expect(tester.takeException(), isNull);

            // Setting
            container.read(activeScreenProvider.notifier).goTo(AppScreen.settings);
            await tester.pump();
            expect(tester.takeException(), isNull);

            // Pertanyaan
            container.read(activeScreenProvider.notifier).goTo(AppScreen.question);
            await tester.pump();
            expect(tester.takeException(), isNull);

            // Meja
            container.read(activeScreenProvider.notifier).goTo(AppScreen.table);
            await tester.pump();
            await tester.pump();
            await tester.pump(AnimationConfig.shuffleDuration);
            await tester.pump(const Duration(milliseconds: 50));
            await tester.pump();
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
