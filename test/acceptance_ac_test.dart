import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:moonfelt/app.dart';
import 'package:moonfelt/config/animation_config.dart';
import 'package:moonfelt/config/app_constants.dart';
import 'package:moonfelt/logic/card_repository.dart';
import 'package:moonfelt/logic/deck_service.dart';
import 'package:moonfelt/logic/meaning_repository.dart';
import 'package:moonfelt/logic/reading_controller.dart';
import 'package:moonfelt/models/app_settings.dart';
import 'package:moonfelt/providers/app_providers.dart';
import 'package:moonfelt/services/settings_service.dart';
import 'package:moonfelt/widgets/card_grid.dart';
import 'package:moonfelt/widgets/circular_reshuffle_button.dart';
import 'package:moonfelt/widgets/focused_cards_view.dart';
import 'package:moonfelt/widgets/meaning_panel.dart';
import 'package:moonfelt/widgets/tarot_card_view.dart';

class _AlwaysReversedRandom implements math.Random {
  final math.Random _inner = math.Random(4101);

  @override
  bool nextBool() => true;

  @override
  double nextDouble() => _inner.nextDouble();

  @override
  int nextInt(int max) => _inner.nextInt(max);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CardLoadResult deck;
  late MeaningLoadResult meaningsId;

  setUpAll(() {
    deck = CardLoadResult(
      cards: CardRepository.parseAndValidate(
        File(AppConstants.cardsJsonAsset).readAsStringSync(),
      ),
    );
    meaningsId = MeaningRepository.parseMeanings(
      File(AppConstants.meaningsIdAsset).readAsStringSync(),
      expectedLanguage: 'id',
    );
  });

  Future<ProviderContainer> startAtTable(
    WidgetTester tester, {
    AppSettings settings = const AppSettings(),
    DeckService? deckService,
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        initialSettingsProvider.overrideWithValue(settings),
        deckLoadProvider.overrideWith((_) async => deck),
        meaningsLoadProvider.overrideWith((_) async => meaningsId),
        if (deckService != null)
          deckServiceProvider.overrideWithValue(deckService),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MoonfeltApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.byKey(const Key('menu_play_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question_skip_button')));
    await tester.pump();
    await tester.pump();

    // Selesaikan animasi kocok & sebar hingga fase picking siap.
    await tester.pump(AnimationConfig.shuffleDuration);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    await tester.pumpAndSettle();
    return container;
  }

  group('Acceptance Criteria (4.1)', () {
    testWidgets(
      'AC-1..AC-5: grid 78 kartu scroll, batas pilihan, arti OFF default, campur klik/Space, dan kocok ulang',
      (tester) async {
        // AC-3: default AppSettings -> showMeaning == false, tidak ada teks arti.
        const defaultSettings = AppSettings();
        expect(defaultSettings.showMeaning, isFalse);

        final container = await startAtTable(tester, settings: defaultSettings);
        final state = container.read(readingProvider);
        expect(state.phase, ReadingPhase.picking);
        expect(state.deck.length, 78);
        expect(find.byType(CardGrid), findsOneWidget);

        // AC-1: scroll grid ke bawah sampai baris terakhir terlihat.
        final listView = tester.widget<ListView>(find.byType(ListView));
        final scrollCtrl = listView.controller!;
        expect(scrollCtrl.offset, 0.0);
        expect(scrollCtrl.position.maxScrollExtent, greaterThan(0.0));

        final gridCenter = tester.getCenter(find.byType(CardGrid));
        final mouse = TestPointer(1, PointerDeviceKind.mouse);
        await tester.sendEventToBinding(mouse.hover(gridCenter));
        for (var i = 0; i < 6; i++) {
          await tester.sendEventToBinding(mouse.scroll(const Offset(0, 320)));
          await tester.pump(const Duration(milliseconds: 120));
        }
        await tester.pumpAndSettle();
        expect(scrollCtrl.offset, closeTo(scrollCtrl.position.maxScrollExtent, 2.0));

        // Kembali ke atas untuk memilih kartu pertama.
        scrollCtrl.jumpTo(0.0);
        await tester.pumpAndSettle();

        // AC-2: klik mengisi slot berurutan, lalu Pilih Acak mengisi sisa 6 slot & nonaktif.
        await tester.tap(
          find
              .descendant(
                of: find.byType(CardGrid),
                matching: find.byType(TarotCardView),
              )
              .first,
        );
        await tester.pump();
        expect(container.read(readingProvider).pickedCards.length, 1);
        expect(find.text('1 / 7'), findsOneWidget);

        await tester.tap(find.byKey(const Key('slotbar_pick_random_button')));
        await tester.pump();
        expect(container.read(readingProvider).pickedCards.length, 7);
        expect(find.text('7 / 7'), findsOneWidget);
        expect(
          tester
              .widget<CardGrid>(find.byType(CardGrid))
              .pickedPositions
              .length,
          7,
        );

        await tester.pumpAndSettle();
        expect(container.read(readingProvider).phase, ReadingPhase.revealing);
        expect(find.byType(FocusedCardsView), findsOneWidget);

        // AC-4: campur buka kartu ke-2 lewat klik langsung dan sisanya via Space.
        final focusedCards = find.descendant(
          of: find.byKey(const ValueKey('focus_row_layout')),
          matching: find.byType(TarotCardView),
        );
        await tester.tap(focusedCards.at(1));
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).revealedSlotIndices, {1});

        for (var i = 0; i < 6; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          await tester.pumpAndSettle();
        }
        expect(container.read(readingProvider).allRevealed, isTrue);

        // AC-3: pastikan tidak ada MeaningPanel saat showMeaning default OFF.
        expect(find.byType(MeaningPanel), findsNothing);
        expect(find.byKey(const Key('active_meaning_panel')), findsNothing);
        expect(find.byKey(const Key('meaning_body_text')), findsNothing);

        // AC-5: kocok ulang mereset pilihan dan memulai generasi pembacaan baru.
        final prevGen = container.read(readingProvider).readingGeneration;
        await tester.tap(find.byType(CircularReshuffleButton));
        await tester.pump();
        final afterReshuffle = container.read(readingProvider);
        expect(afterReshuffle.readingGeneration, prevGen + 1);
        expect(afterReshuffle.phase, ReadingPhase.shuffling);
        expect(afterReshuffle.pickedCards, isEmpty);
        expect(afterReshuffle.revealedSlotIndices, isEmpty);
      },
    );

    testWidgets(
      'AC-9: dengan arti ON, membuka 1 kartu langsung menampilkan MeaningPanel tanpa menunggu kartu lain',
      (tester) async {
        final container = await startAtTable(
          tester,
          settings: const AppSettings(showMeaning: true, cardCount: 4),
        );

        await tester.tap(find.byKey(const Key('slotbar_pick_random_button')));
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).phase, ReadingPhase.revealing);
        expect(find.byKey(const Key('active_meaning_panel')), findsNothing);

        // Buka hanya kartu pertama -> panel arti langsung muncul tanpa menunggu 3 kartu sisa.
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).revealedSlotIndices.length, 1);
        expect(find.byKey(const Key('active_meaning_panel')), findsOneWidget);
        expect(find.byKey(const Key('split_mini_strip')), findsOneWidget);
        expect(find.byKey(const Key('meaning_body_text')), findsOneWidget);
      },
    );

    testWidgets(
      'AC-12: kartu terbalik tidak membocorkan orientasi di punggung dan memutar sisi depan 180 derajat',
      (tester) async {
        final container = await startAtTable(
          tester,
          settings: const AppSettings(
            allowReversed: true,
            cardCount: 1,
            showMeaning: false,
          ),
          deckService: DeckService(random: _AlwaysReversedRandom()),
        );

        await tester.tap(find.byKey(const Key('slotbar_pick_random_button')));
        await tester.pumpAndSettle();

        final picked = container.read(readingProvider).pickedCards.single;
        expect(picked.reversed, isTrue);

        // Sebelum dibuka, punggung tidak memutar/menampilkan penanda terbalik.
        expect(
          find.byKey(ValueKey('reversed_front_${picked.card.id}')),
          findsNothing,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        expect(
          find.byKey(ValueKey('reversed_front_${picked.card.id}')),
          findsOneWidget,
        );
      },
    );

    test(
      'AC-8 & AC-10: setting bertahan antar instance dan ke-78 kartu punya arti ID+EN termasuk reversed',
      () async {
        // AC-8: persist & reload antar instance SettingsService.
        SharedPreferences.setMockInitialValues({});
        final saver = SettingsService();
        const saved = AppSettings(
          showMeaning: true,
          cardCount: 5,
          language: 'en',
          showCardName: false,
          allowReversed: true,
          cleanMode: true,
          cleanModeDelaySec: 9,
          sfxEnabled: false,
          sfxVolume: 0.7,
        );
        await saver.save(saved);

        final reloader = SettingsService();
        final loaded = await reloader.load();
        expect(loaded, saved);

        // AC-10: 78 kartu ID & EN valid dan punya teks reversed non-kosong.
        final idMap = jsonDecode(File(AppConstants.meaningsIdAsset).readAsStringSync())
            as Map<String, dynamic>;
        final enMap = jsonDecode(File(AppConstants.meaningsEnAsset).readAsStringSync())
            as Map<String, dynamic>;
        final idCards = idMap['cards'] as Map<String, dynamic>;
        final enCards = enMap['cards'] as Map<String, dynamic>;

        for (final card in deck.cards) {
          final idMeaning = meaningsId.meaningFor(card.id);
          expect(idMeaning, isNotNull, reason: 'ID missing ${card.id}');
          expect(idCards.containsKey(card.id), isTrue);
          expect(enCards.containsKey(card.id), isTrue);
          final enEntry = enCards[card.id] as Map<String, dynamic>;
          expect((enEntry['upright'] as String).trim(), isNotEmpty);
          expect((enEntry['reversed'] as String).trim(), isNotEmpty);
        }
      },
    );
  });
}
