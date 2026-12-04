import 'dart:math' as math;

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

        expect(find.text('THE FOOL (TERBALIK)'), findsOneWidget);
        expect(find.text('THE MAGICIAN'), findsOneWidget);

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

        expect(find.text('THE FOOL (REVERSED)'), findsOneWidget);
        expect(find.text('THE MAGICIAN'), findsOneWidget);
      },
    );
  });
}
