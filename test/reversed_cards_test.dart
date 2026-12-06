import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/config/app_theme.dart';
import 'package:arcana_table/models/card_meaning.dart';
import 'package:arcana_table/models/drawn_card.dart';
import 'package:arcana_table/models/tarot_card.dart';
import 'package:arcana_table/widgets/focused_cards_view.dart';
import 'package:arcana_table/widgets/meaning_panel.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final cinzelLoader = FontLoader('Cinzel')
      ..addFont(rootBundle.load('assets/fonts/Cinzel-SemiBold.ttf'));
    final jakartaLoader = FontLoader('PlusJakartaSans')
      ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-SemiBold.ttf'));
    await Future.wait([cinzelLoader.load(), jakartaLoader.load()]);
  });

  const sampleCard = TarotCard(
    id: 'major_00',
    suit: 'major',
    number: 0,
    nameEn: 'The Fool',
    image: 'assets/cards/front/major_00.webp',
  );

  final sampleMeaningNullRev = CardMeaning(
    cardId: 'major_00',
    name: 'The Fool',
    keywords: const ['awal baru', 'spontanitas', 'keyakinan'],
    upright: 'Teks upright contoh.',
    reversed: null,
  );

  final sampleMeaningWithRev = CardMeaning(
    cardId: 'major_00',
    name: 'The Fool',
    keywords: const ['awal baru', 'spontanitas', 'keyakinan'],
    upright: 'Teks upright contoh.',
    reversed: 'Teks reversed khusus.',
  );

  group('Reversed Cards Presentation (3.1)', () {
    testWidgets('rotates ONLY front face 180 deg and keeps back face identical', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 140,
                    child: TarotCardView(
                      card: sampleCard,
                      isFaceUp: false,
                      isReversed: true,
                    ),
                  ),
                  SizedBox(width: 16),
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

      // Sisi depan berotasi pi radian (180 derajat), hanya pada kartu terbuka (1 widget).
      final rotatedFinder = find.byKey(const ValueKey('reversed_front_major_00'));
      expect(rotatedFinder, findsOneWidget);
      final transform = tester.widget<Transform>(rotatedFinder);
      expect(transform.transform.entry(0, 0), closeTo(math.cos(math.pi), 1e-6));
    });

    testWidgets(
      'MeaningPanel keeps clean title, shows localized gold chip, and handles reversed/fallback texts',
      (tester) async {
        // Bahasa Indonesia + fallback karena reversed masih null.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: MeaningPanel(
                card: sampleCard,
                displayName: 'The Fool',
                cardPosition: 1,
                totalCards: 3,
                isReversed: true,
                language: 'id',
                meaning: sampleMeaningNullRev,
              ),
            ),
          ),
        );

        expect(
          tester.widget<Text>(find.byKey(const Key('meaning_card_title'))).data,
          'The Fool',
        );
        expect(find.byKey(const Key('meaning_reversed_chip')), findsOneWidget);
        expect(find.text('TERBALIK'), findsOneWidget);
        expect(find.text('Teks upright contoh.'), findsOneWidget);

        // Bahasa Inggris + teks reversed tersedia.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: MeaningPanel(
                card: sampleCard,
                displayName: 'The Fool',
                cardPosition: 1,
                totalCards: 3,
                isReversed: true,
                language: 'en',
                meaning: sampleMeaningWithRev,
              ),
            ),
          ),
        );

        expect(find.text('REVERSED'), findsOneWidget);
        expect(find.text('Teks reversed khusus.'), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(const Key('meaning_card_title'))).data,
          'The Fool',
        );
      },
    );

    testWidgets(
      'FocusedCardsView appends localized (TERBALIK)/(REVERSED) to reversed card captions only',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const secondCard = TarotCard(
          id: 'major_01',
          suit: 'major',
          number: 1,
          nameEn: 'The Magician',
          image: 'assets/cards/front/major_01.webp',
        );

        final picked = [
          const DrawnCard(card: sampleCard, reversed: true, tablePosition: 0),
          const DrawnCard(card: secondCard, reversed: false, tablePosition: 1),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: FocusedCardsView(
                pickedCards: picked,
                revealedSlotIndices: const {0, 1},
                flipCompletedSlots: const {0, 1},
                showCardName: true,
                showMeaning: false,
                language: 'id',
                isFocusing: false,
                onFocusComplete: () {},
              ),
            ),
          ),
        );

        expect(find.text('THE FOOL'), findsOneWidget);
        expect(find.text('(TERBALIK)'), findsOneWidget);
        expect(find.text('THE MAGICIAN'), findsOneWidget);
        expect(find.text('(REVERSED)'), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: FocusedCardsView(
                pickedCards: picked,
                revealedSlotIndices: const {0, 1},
                flipCompletedSlots: const {0, 1},
                showCardName: true,
                showMeaning: false,
                language: 'en',
                isFocusing: false,
                onFocusComplete: () {},
              ),
            ),
          ),
        );

        expect(find.text('THE FOOL'), findsOneWidget);
        expect(find.text('(REVERSED)'), findsOneWidget);
        expect(find.text('THE MAGICIAN'), findsOneWidget);
        expect(find.text('(TERBALIK)'), findsNothing);
      },
    );

    testWidgets(
      'V11 captions render longest names + orientation on separate top-aligned lines without ellipsis at 1280x720 and 1920x1080',
      (tester) async {
        const cards7 = [
          TarotCard(
            id: 'pentacles_12',
            suit: 'pentacles',
            number: 12,
            nameEn: 'Knight of Pentacles',
            image: 'assets/cards/front/pentacles_12.webp',
          ),
          TarotCard(
            id: 'major_10',
            suit: 'major',
            number: 10,
            nameEn: 'Wheel of Fortune',
            image: 'assets/cards/front/major_10.webp',
          ),
          TarotCard(
            id: 'major_02',
            suit: 'major',
            number: 2,
            nameEn: 'The High Priestess',
            image: 'assets/cards/front/major_02.webp',
          ),
          sampleCard,
          TarotCard(
            id: 'major_01',
            suit: 'major',
            number: 1,
            nameEn: 'The Magician',
            image: 'assets/cards/front/major_01.webp',
          ),
          TarotCard(
            id: 'cups_03',
            suit: 'cups',
            number: 3,
            nameEn: 'Three of Cups',
            image: 'assets/cards/front/cups_03.webp',
          ),
          TarotCard(
            id: 'swords_13',
            suit: 'swords',
            number: 13,
            nameEn: 'Queen of Swords',
            image: 'assets/cards/front/swords_13.webp',
          ),
        ];

        final picked = [
          for (var i = 0; i < cards7.length; i++)
            DrawnCard(
              card: cards7[i],
              reversed: i < 3,
              tablePosition: i,
            ),
        ];

        const sizes = [Size(1280, 720), Size(1920, 1080)];
        const languages = ['id', 'en'];

        for (final size in sizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          for (final lang in languages) {
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.darkTheme,
                home: Scaffold(
                  body: FocusedCardsView(
                    pickedCards: picked,
                    revealedSlotIndices: {0, 1, 2, 3, 4, 5, 6},
                    flipCompletedSlots: {0, 1, 2, 3, 4, 5, 6},
                    showCardName: true,
                    showMeaning: false,
                    language: lang,
                    isFocusing: false,
                    onFocusComplete: () {},
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);

            final cardRenderWidth =
                tester.getSize(find.byType(TarotCardView).first).width;
            final expectedTag = lang == 'en' ? '(REVERSED)' : '(TERBALIK)';
            final tags = tester.widgetList<Text>(find.text(expectedTag)).toList();
            expect(tags.length, 3);
            for (final t in tags) {
              expect(t.overflow, isNot(TextOverflow.ellipsis));
            }

            final baseTopY = tester.getTopLeft(find.text('THE FOOL')).dy;
            for (final longName in const [
              'KNIGHT OF PENTACLES',
              'WHEEL OF FORTUNE',
              'THE HIGH PRIESTESS',
            ]) {
              final finder = find.text(longName);
              expect(finder, findsOneWidget);
              final textWidget = tester.widget<Text>(finder);
              expect(textWidget.overflow, isNot(TextOverflow.ellipsis));
              expect(textWidget.maxLines, 2);

              final painter = TextPainter(
                text: TextSpan(
                  text: longName,
                  style: AppTheme.cardCaptionStyle,
                ),
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                maxLines: 2,
              )..layout(maxWidth: cardRenderWidth);
              expect(
                painter.didExceedMaxLines,
                isFalse,
                reason: '$longName truncated at $size ($lang)',
              );
              painter.dispose();

              expect(
                tester.getTopLeft(finder).dy,
                closeTo(baseTopY, 0.1),
                reason: '$longName not top-aligned with THE FOOL at $size',
              );
            }
          }
        }
        tester.view.resetPhysicalSize();
      },
    );
  });
}
