import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/config/app_theme.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/logic/meaning_repository.dart';
import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/models/card_meaning.dart';
import 'package:arcana_table/models/drawn_card.dart';
import 'package:arcana_table/models/tarot_card.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/services/settings_service.dart';
import 'package:arcana_table/widgets/focused_cards_view.dart';
import 'package:arcana_table/widgets/meaning_panel.dart';
import 'package:arcana_table/widgets/meaning_toggle_button.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<TarotCard> allCards;
  late MeaningLoadResult idMeanings;
  late TarotCard longestCard;

  setUpAll(() {
    allCards = CardRepository.parseAndValidate(
      File(AppConstants.cardsJsonAsset).readAsStringSync(),
    );
    idMeanings = MeaningRepository.parseMeanings(
      File(AppConstants.meaningsIdAsset).readAsStringSync(),
      expectedLanguage: 'id',
    );
    // Cari kartu dengan teks arti terpanjang di meanings_id.json untuk uji tanpa scroll.
    final raw =
        jsonDecode(File(AppConstants.meaningsIdAsset).readAsStringSync())
            as Map<String, dynamic>;
    final cardsMap = raw['cards'] as Map<String, dynamic>;
    var bestId = allCards.first.id;
    var bestLen = -1;
    for (final entry in cardsMap.entries) {
      final text = (entry.value as Map<String, dynamic>)['upright'] as String;
      if (text.length > bestLen) {
        bestLen = text.length;
        bestId = entry.key;
      }
    }
    longestCard = allCards.firstWhere((c) => c.id == bestId);
  });

  group('MeaningPanel & Split Layout (2.6)', () {
    testWidgets(
      'flips first card in row, transitions to split, flips subsequent cards at midpoint, and cross-fades open cards',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final picked = [
          DrawnCard(card: allCards[0], reversed: false, tablePosition: 0),
          DrawnCard(card: allCards[1], reversed: false, tablePosition: 1),
          DrawnCard(card: allCards[2], reversed: false, tablePosition: 2),
        ];

        final revealed = <int>{};
        final flipDone = <int>{};
        int? activeSlot;
        int? lastRevealed;

        void revealSlot(StateSetter setState, int slot) {
          if (revealed.contains(slot)) return;
          setState(() {
            revealed.add(slot);
            activeSlot = slot;
            lastRevealed = slot;
          });
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return FocusedCardsView(
                    pickedCards: picked,
                    revealedSlotIndices: revealed,
                    flipCompletedSlots: flipDone,
                    showCardName: true,
                    showMeaning: true,
                    activeSlotIndex: activeSlot,
                    lastRevealedSlotIndex: lastRevealed,
                    isFocusing: false,
                    topInset: AppTheme.responsiveHeaderHeight(720),
                    meaningResolver: (card) => idMeanings.meaningFor(card.id),
                    onFocusComplete: () {},
                    onCardTap: (slot) => revealSlot(setState, slot),
                    onSelectActiveCard: (slot) => setState(() {
                      activeSlot = slot;
                    }),
                    onCardFlipComplete: (slot) => setState(() {
                      flipDone.add(slot);
                    }),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Awal: deret kartu besar tertutup, belum masuk mode split.
        expect(find.byKey(const Key('focus_row_layout')), findsOneWidget);
        expect(find.byType(MeaningPanel), findsNothing);

        // Buka kartu pertama: masih flip di deret besar sebelum flip selesai.
        await tester.tap(find.byType(GestureDetector).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(MeaningPanel), findsNothing);

        // Setelah flip selesai + transisi split 500 ms -> masuk mode split dengan kartu 1 aktif.
        await tester.pump(AnimationConfig.flipDuration);
        await tester.pump(AnimationConfig.splitTransitionDuration);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('focus_split_layout')), findsOneWidget);
        expect(find.byKey(const Key('split_mini_strip')), findsOneWidget);
        expect(find.text('KARTU 1 / 3'), findsOneWidget);
        expect(
          find.text(idMeanings.meaningFor(picked[0].card.id)!.upright),
          findsOneWidget,
        );

        // Buka kartu kedua lewat kartu mini tertutup -> panel bersembunyi sebelum titik tengah 90 derajat.
        await tester.tap(find.byKey(const Key('mini_card_1')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Teks kartu ke-2 belum boleh bocor sebelum titik tengah 90 derajat.
        expect(
          find.text(idMeanings.meaningFor(picked[1].card.id)!.upright),
          findsNothing,
        );

        // Lewati titik tengah flip + fade/geser panel ~200 ms -> kartu 2 tampil lengkap.
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(AnimationConfig.meaningPanelRevealDuration);
        await tester.pumpAndSettle();

        expect(find.text('KARTU 2 / 3'), findsOneWidget);
        expect(
          find.text(idMeanings.meaningFor(picked[1].card.id)!.upright),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Klik kartu mini 0 yang SUDAH terbuka -> langsung berganti lewat skala+geser 160 ms tanpa Opacity/FadeTransition.
        await tester.tap(find.byKey(const Key('mini_card_0')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        final openActiveCards = find.byWidgetPredicate(
          (w) =>
              w is TarotCardView &&
              w.key is ValueKey<String> &&
              (w.key as ValueKey<String>).value.startsWith('active_open_'),
        );
        expect(openActiveCards, findsOneWidget);
        expect(
          find.byKey(const ValueKey('active_open_0')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(FocusedCardsView),
            matching: find.ancestor(
              of: openActiveCards,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Opacity || w is AnimatedOpacity || w is FadeTransition,
              ),
            ),
          ),
          findsNothing,
        );

        await tester.pump(AnimationConfig.cardSwitchDuration);
        await tester.pumpAndSettle();

        expect(find.text('KARTU 1 / 3'), findsOneWidget);
        expect(
          find.text(idMeanings.meaningFor(picked[0].card.id)!.upright),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'V12 transitions sequentially (90ms fade-out then 140ms fade-in) with single title and no Opacity over BackdropFilter',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        expect(
          AnimationConfig.meaningPanelFadeOutDurationMs +
              AnimationConfig.meaningPanelFadeInDurationMs,
          lessThanOrEqualTo(250),
        );

        final picked = [
          DrawnCard(card: allCards[0], reversed: false, tablePosition: 0),
          DrawnCard(card: allCards[1], reversed: false, tablePosition: 1),
        ];
        var activeSlot = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return FocusedCardsView(
                    pickedCards: picked,
                    revealedSlotIndices: const {0, 1},
                    flipCompletedSlots: const {0, 1},
                    showCardName: true,
                    showMeaning: true,
                    activeSlotIndex: activeSlot,
                    lastRevealedSlotIndex: 1,
                    isFocusing: false,
                    topInset: AppTheme.responsiveHeaderHeight(720),
                    meaningResolver: (card) => idMeanings.meaningFor(card.id),
                    onFocusComplete: () {},
                    onSelectActiveCard: (slot) => setState(() {
                      activeSlot = slot;
                    }),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final backdropInsideFocus = find.descendant(
          of: find.byType(MeaningPanel),
          matching: find.byType(BackdropFilter),
        );
        expect(backdropInsideFocus, findsOneWidget);
        final backdropAncestors = find.descendant(
          of: find.byType(FocusedCardsView),
          matching: find.ancestor(
            of: backdropInsideFocus,
            matching: find.byWidgetPredicate(
              (w) => w is Opacity || w is AnimatedOpacity || w is FadeTransition,
            ),
          ),
        );
        expect(backdropAncestors, findsNothing);

        final title0 = picked[0].card.nameEn;
        final title1 = picked[1].card.nameEn;

        // Pilih kartu kedua -> fase keluar 90 ms (masih hanya 1 judul: kartu 0).
        await tester.tap(find.byKey(const Key('mini_card_1')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 45));

        expect(find.byKey(const Key('meaning_card_title')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(MeaningPanel),
            matching: find.text(title0),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(MeaningPanel),
            matching: find.text(title1),
          ),
          findsNothing,
        );
        final fadingOutTitle = tester.widget<Text>(
          find.byKey(const Key('meaning_card_title')),
        );
        expect(fadingOutTitle.style!.color!.a, lessThan(1.0));

        // Selesai keluar (>= 90 ms) -> tukar konten lalu masuk fase fade-in kartu 1.
        await tester.pump(const Duration(milliseconds: 46));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 70));

        expect(find.byKey(const Key('meaning_card_title')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(MeaningPanel),
            matching: find.text(title1),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(MeaningPanel),
            matching: find.text(title0),
          ),
          findsNothing,
        );

        // Selesai seluruh transisi (45 + 46 + 70 + 75 = 236 ms <= 250 ms) -> teks penuh.
        await tester.pump(const Duration(milliseconds: 75));
        final settledTitle = tester.widget<Text>(
          find.byKey(const Key('meaning_card_title')),
        );
        expect(settledTitle.style!.color!.a, closeTo(1.0, 0.01));
        expect(backdropAncestors, findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders calm fallback without crash when card meaning is missing',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: MeaningPanel(
                card: allCards[0],
                displayName: allCards[0].nameEn,
                cardPosition: 1,
                totalCards: 3,
                meaning: null,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('KARTU 1 / 3'), findsOneWidget);
        expect(find.text(allCards[0].nameEn), findsOneWidget);
        expect(
          find.text('Teks arti tidak tersedia untuk kartu ini.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    for (final size in const [
      Size(1280, 720),
      Size(1280, 800),
      Size(1920, 1080),
    ]) {
      testWidgets(
        'fits split layout without overflow or question overlap at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          SharedPreferences.setMockInitialValues({});
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final scrollController = ScrollController();
          addTearDown(scrollController.dispose);

          final picked = <DrawnCard>[
            DrawnCard(card: longestCard, reversed: false, tablePosition: 0),
            for (var i = 1; i < 7; i++)
              DrawnCard(card: allCards[i], reversed: false, tablePosition: i),
          ];

          final headerH = AppTheme.responsiveHeaderHeight(size.height);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.darkTheme,
              home: Scaffold(
                body: Stack(
                  children: [
                    FocusedCardsView(
                      pickedCards: picked,
                      revealedSlotIndices: const {0},
                      flipCompletedSlots: const {0},
                      showCardName: true,
                      showMeaning: true,
                      activeSlotIndex: 0,
                      lastRevealedSlotIndex: 0,
                      isFocusing: false,
                      topInset: headerH,
                      meaningResolver: (card) =>
                          card.id == longestCard.id
                              ? idMeanings.meaningFor(longestCard.id)
                              : CardMeaning(
                                  cardId: card.id,
                                  name: card.nameEn,
                                  keywords: const ['satu', 'dua'],
                                  upright: 'Teks singkat.',
                                ),
                      onFocusComplete: () {},
                      meaningScrollController: scrollController,
                    ),
                    Positioned(
                      top: 0,
                      left: AppTheme.tableCornerClearance,
                      right: AppTheme.tableCornerClearance,
                      height: headerH,
                      child: const Center(
                        child: Text(
                          '"Bagaimana menjaga ketenangan saat banyak perubahan?"',
                          key: Key('reading_question_banner'),
                          style: AppTheme.questionBannerStyle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);

          final bannerRect = tester.getRect(
            find.byKey(const Key('reading_question_banner')),
          );
          final indicatorRect = tester.getRect(
            find.byKey(const Key('meaning_card_indicator')),
          );
          final panelRect = tester.getRect(find.byType(MeaningPanel));
          final stripRect = tester.getRect(
            find.byKey(const Key('split_mini_strip')),
          );

          // Banner pertanyaan dan indikator KARTU i / N tidak boleh saling menimpa.
          expect(bannerRect.bottom, lessThanOrEqualTo(indicatorRect.top));
          expect(panelRect.bottom, lessThanOrEqualTo(stripRect.top));
          expect(stripRect.bottom, lessThanOrEqualTo(size.height));
          expect(stripRect.left, greaterThanOrEqualTo(0.0));
          expect(stripRect.right, lessThanOrEqualTo(size.width));

          // Panel teks normal 25-45 kata tidak boleh memerlukan scroll internal.
          expect(scrollController.position.maxScrollExtent, 0.0);

          // Pastikan juga verifikasi aliran aplikasi utuh dengan ukuran 1280x720 tidak bermasalah.
          if (size == const Size(1280, 720)) {
            final container = ProviderContainer(
              overrides: [
                initialSettingsProvider.overrideWithValue(
                  const AppSettings(showMeaning: true, cardCount: 2),
                ),
                deckLoadProvider.overrideWith(
                  (_) async => CardLoadResult(cards: allCards),
                ),
                meaningsLoadProvider.overrideWith((_) async => idMeanings),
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
            await tester.tap(find.text('Play'));
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField), 'Fokus minggu ini?');
            await tester.tap(find.text('Mulai Baca'));
            await tester.pump();
            await tester.pump();
            await tester.pump(AnimationConfig.shuffleDuration);
            await tester.pump(const Duration(milliseconds: 50));
            await tester.pump();
            await tester.sendKeyEvent(LogicalKeyboardKey.space);
            await tester.pumpAndSettle();
            await tester.tap(find.text('Pilih Acak'));
            await tester.pumpAndSettle();
            await tester.sendKeyEvent(LogicalKeyboardKey.space);
            await tester.pumpAndSettle();

            final qRect = tester.getRect(
              find.byKey(const Key('reading_question_banner')),
            );
            final indRect = tester.getRect(
              find.byKey(const Key('meaning_card_indicator')),
            );
            expect(qRect.bottom, lessThanOrEqualTo(indRect.top));
            expect(tester.takeException(), isNull);
          }
        },
      );
    }

    testWidgets(
      'quick meaning toggle handles pre-reveal ON, mid-reading ON (last revealed active), and OFF without losing open cards',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final container = ProviderContainer(
          overrides: [
            initialSettingsProvider.overrideWithValue(
              const AppSettings(
                showMeaning: false,
                cardCount: 3,
                showCardName: true,
              ),
            ),
            deckLoadProvider.overrideWith(
              (_) async => CardLoadResult(cards: allCards),
            ),
            meaningsLoadProvider.overrideWith((_) async => idMeanings),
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

        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih Acak'));
        await tester.pumpAndSettle();

        // 1) Nyalakan toggle arti saat belum ada kartu terbuka -> tetap deret besar tertutup.
        await tester.tap(find.byType(MeaningToggleButton));
        await tester.pumpAndSettle();
        expect(container.read(settingsProvider).showMeaning, isTrue);
        expect(find.byKey(const Key('focus_row_layout')), findsOneWidget);
        expect(find.byType(MeaningPanel), findsNothing);
        expect((await SettingsService().load()).showMeaning, isTrue);

        // Matikan kembali sebelum membuka kartu.
        await tester.tap(find.byType(MeaningToggleButton));
        await tester.pumpAndSettle();
        expect(container.read(settingsProvider).showMeaning, isFalse);

        // Buka kartu indeks 1 dulu, lalu indeks 0 -> keduanya terbuka dengan arti OFF.
        final rowCards = find.descendant(
          of: find.byType(FocusedCardsView),
          matching: find.byType(TarotCardView),
        );
        await tester.tap(rowCards.at(1));
        await tester.pumpAndSettle();
        await tester.tap(rowCards.at(0));
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).revealedSlotIndices, {1, 0});
        expect(find.byType(MeaningPanel), findsNothing);

        // 2) Nyalakan toggle arti saat sebagian kartu sudah terbuka -> split dengan kartu terakhir dibuka (indeks 0 = KARTU 1 / 3).
        await tester.tap(find.byType(MeaningToggleButton));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('focus_split_layout')), findsOneWidget);
        expect(find.text('KARTU 1 / 3'), findsOneWidget);
        final card0 = container.read(readingProvider).pickedCards[0].card;
        expect(
          find.text(idMeanings.meaningFor(card0.id)!.upright),
          findsOneWidget,
        );

        // 3) Matikan toggle arti di tengah pembacaan -> kembali ke deret besar, kartu yang sudah dibuka tetap terbuka.
        await tester.tap(find.byType(MeaningToggleButton));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('focus_row_layout')), findsOneWidget);
        expect(find.byType(MeaningPanel), findsNothing);
        expect(container.read(readingProvider).revealedSlotIndices, {1, 0});
        expect(find.text(card0.nameEn.toUpperCase()), findsOneWidget);
        expect((await SettingsService().load()).showMeaning, isFalse);
      },
    );
  });
}
