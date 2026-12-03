import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/logic/meaning_repository.dart';
import 'package:arcana_table/logic/reading_controller.dart';
import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/widgets/card_grid.dart';
import 'package:arcana_table/widgets/circular_reshuffle_button.dart';
import 'package:arcana_table/widgets/focused_cards_view.dart';
import 'package:arcana_table/widgets/meaning_panel.dart';
import 'package:arcana_table/widgets/shuffle_animation.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CardLoadResult preloadedDeck;
  late MeaningLoadResult preloadedMeaningsId;

  setUpAll(() {
    final raw = File(AppConstants.cardsJsonAsset).readAsStringSync();
    preloadedDeck = CardLoadResult(cards: CardRepository.parseAndValidate(raw));
    final rawMeanings = File(
      AppConstants.meaningsIdAsset,
    ).readAsStringSync();
    preloadedMeaningsId = MeaningRepository.parseMeanings(
      rawMeanings,
      expectedLanguage: 'id',
    );
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    AppSettings initialSettings = const AppSettings(),
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        initialSettingsProvider.overrideWithValue(initialSettings),
        deckLoadProvider.overrideWith((_) async => preloadedDeck),
        meaningsLoadProvider.overrideWith((_) async => preloadedMeaningsId),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ArcanaTableApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    return container;
  }

  group('End-to-end Table Flow (v0.1)', () {
    testWidgets(
      'Menu -> Play -> shuffle -> deal -> pick -> focus -> reveal -> reshuffle -> Esc',
      (tester) async {
        final container = await pumpApp(
          tester,
          initialSettings: const AppSettings(
            showMeaning: false,
            cardCount: 3,
            showCardName: true,
          ),
        );

        // Masuk dari Menu -> Play -> lewati layar pertanyaan -> meja.
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();

        expect(find.byType(ShuffleAnimation), findsOneWidget);
        expect(container.read(readingProvider).phase, ReadingPhase.shuffling);

        // R diabaikan saat animasi kocok berjalan.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
        await tester.pump();
        expect(container.read(readingProvider).readingGeneration, 1);

        // Selesaikan kocok -> masuk dealing.
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        expect(container.read(readingProvider).phase, ReadingPhase.dealing);
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.byKey(const Key('picking_hint_opacity')),
              )
              .opacity,
          0.0,
        );

        // Selesaikan sebar -> masuk picking.
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).phase, ReadingPhase.picking);
        expect(find.byType(CardGrid), findsOneWidget);
        expect(
          find.ancestor(
            of: find.byType(CardGrid),
            matching: find.byType(ShaderMask),
          ),
          findsOneWidget,
        );
        expect(find.text('0 / 3'), findsOneWidget);
        expect(find.text('PILIH 3 KARTU'), findsOneWidget);
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.byKey(const Key('picking_hint_opacity')),
              )
              .opacity,
          1.0,
        );
        expect(
          tester.getRect(find.text('PILIH 3 KARTU')).bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(CardGrid)).top),
        );
        expect(
          tester.getRect(find.byType(CircularReshuffleButton)).bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(CardGrid)).top),
        );

        // Scroll meja via tombol ArrowDown.
        final listView = tester.widget<ListView>(find.byType(ListView));
        final scrollCtrl = listView.controller!;
        expect(scrollCtrl.offset, 0.0);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(scrollCtrl.offset, greaterThan(0.0));
        scrollCtrl.jumpTo(0.0);
        await tester.pumpAndSettle();

        // Pilih 1 kartu via klik di grid, lalu isi sisanya via Pilih Acak.
        final firstCard = find
            .descendant(
              of: find.byType(CardGrid),
              matching: find.byType(TarotCardView),
            )
            .first;
        await tester.tap(firstCard);
        await tester.pump();
        expect(find.text('1 / 3'), findsOneWidget);
        expect(find.text('PILIH 2 KARTU LAGI'), findsOneWidget);

        await tester.tap(find.text('Pilih Acak'));
        await tester.pump();
        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.text('PILIH 3 KARTU'), findsNothing);
        expect(find.text('PILIH 2 KARTU LAGI'), findsNothing);

        // Selesaikan penerbangan kartu + fokus -> masuk revealing.
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).phase, ReadingPhase.revealing);
        expect(find.byType(FocusedCardsView), findsOneWidget);

        final picked = container.read(readingProvider).pickedCards;

        // Campur buka dengan klik kartu indeks 1, lalu Space untuk indeks 0 & 2.
        final focusedCards = find.descendant(
          of: find.byType(FocusedCardsView),
          matching: find.byType(TarotCardView),
        );
        await tester.tap(focusedCards.at(1));
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).revealedSlotIndices, {1});
        expect(
          find.text(picked[1].card.nameEn.toUpperCase()),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).revealedSlotIndices, {1, 0});

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).allRevealed, isTrue);

        // Kocok ulang dengan tombol R -> reset ke shuffling generasi 2.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
        await tester.pump();
        expect(container.read(readingProvider).phase, ReadingPhase.shuffling);
        expect(container.read(readingProvider).readingGeneration, 2);
        expect(container.read(readingProvider).pickedCards, isEmpty);

        // Selesaikan kocok & sebar lagi, lalu uji tombol lingkaran reshuffle & Esc.
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).phase, ReadingPhase.picking);

        await tester.tap(find.byType(CircularReshuffleButton));
        await tester.pump();
        expect(container.read(readingProvider).readingGeneration, 3);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Play'), findsOneWidget);
        expect(container.read(readingProvider).deck, isEmpty);
      },
    );

    testWidgets(
      'shows zero MeaningPanel when showMeaning is false and shows MeaningPanel when true',
      (tester) async {
        final containerOff = await pumpApp(
          tester,
          initialSettings: const AppSettings(
            showMeaning: false,
            cardCount: 1,
            showCardName: true,
          ),
        );

        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pilih Acak'));
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        final pickedOff = containerOff.read(readingProvider).pickedCards.single;
        expect(find.text(pickedOff.card.nameEn.toUpperCase()), findsOneWidget);
        expect(find.byType(MeaningPanel), findsNothing);
      },
    );

    testWidgets(
      'displays MeaningPanel immediately after first card reveal when showMeaning is true',
      (tester) async {
        final container = await pumpApp(
          tester,
          initialSettings: const AppSettings(
            showMeaning: true,
            cardCount: 1,
            showCardName: true,
          ),
        );

        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pilih Acak'));
        await tester.pumpAndSettle();

        // Sebelum dibuka, panel arti belum tampil.
        expect(find.byType(MeaningPanel), findsNothing);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        final picked = container.read(readingProvider).pickedCards.single;
        expect(find.byType(MeaningPanel), findsOneWidget);
        expect(find.text('KARTU 1 / 1'), findsOneWidget);
        expect(find.byKey(const Key('meaning_card_title')), findsOneWidget);
        expect(find.text(picked.card.nameEn), findsOneWidget);
        expect(find.byKey(const Key('meaning_body_text')), findsOneWidget);
        // Caption uppercase di bawah kartu aktif tidak ganda saat mode arti ON.
        expect(find.text(picked.card.nameEn.toUpperCase()), findsNothing);
      },
    );

    testWidgets(
      'skips deal animation immediately on Space without picking any card',
      (tester) async {
        final container = await pumpApp(tester);

        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        expect(container.read(readingProvider).phase, ReadingPhase.dealing);

        await tester.pump(const Duration(milliseconds: 400));
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        expect(container.read(readingProvider).phase, ReadingPhase.picking);
        expect(container.read(readingProvider).pickedCards, isEmpty);
        expect(find.text('PILIH 7 KARTU'), findsOneWidget);
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.byKey(const Key('picking_hint_opacity')),
              )
              .opacity,
          1.0,
        );
      },
    );

    testWidgets(
      'skips deal animation immediately on table click without picking any card',
      (tester) async {
        final container = await pumpApp(tester);

        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        expect(container.read(readingProvider).phase, ReadingPhase.dealing);

        await tester.pump(const Duration(milliseconds: 400));
        await tester.tapAt(const Offset(400, 320));
        await tester.pump();

        expect(container.read(readingProvider).phase, ReadingPhase.picking);
        expect(container.read(readingProvider).pickedCards, isEmpty);
      },
    );
  });
}
