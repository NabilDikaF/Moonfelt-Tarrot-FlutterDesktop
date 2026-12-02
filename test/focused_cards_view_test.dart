import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/models/drawn_card.dart';
import 'package:arcana_table/widgets/focused_cards_view.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  final cards = CardRepository.buildFallbackDeck();
  final picked = [
    DrawnCard(card: cards[0], reversed: false, tablePosition: 0),
    DrawnCard(card: cards[1], reversed: false, tablePosition: 1),
    DrawnCard(card: cards[2], reversed: false, tablePosition: 2),
  ];

  group('FocusedCardsView', () {
    testWidgets('shows caption fade-in after flip completes when showCardName is true', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final revealed = <int>{};
      final flipDone = <int>{};
      var focusDone = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return FocusedCardsView(
                  pickedCards: picked,
                  revealedSlotIndices: revealed,
                  flipCompletedSlots: flipDone,
                  showCardName: true,
                  isFocusing: false,
                  onFocusComplete: () => focusDone++,
                  onCardTap: (index) => setState(() => revealed.add(index)),
                  onCardFlipComplete: (index) =>
                      setState(() => flipDone.add(index)),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sebelum dibuka, semua caption memiliki opacity 0.
      final opacitiesBefore = tester
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .map((w) => w.opacity)
          .toList();
      expect(opacitiesBefore, [0.0, 0.0, 0.0]);
      expect(focusDone, 0);

      // Klik kartu tengah (index 1).
      await tester.tap(find.byType(TarotCardView).at(1));
      await tester.pump();
      await tester.pump(AnimationConfig.flipDuration);
      await tester.pumpAndSettle();

      final opacitiesAfter = tester
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .map((w) => w.opacity)
          .toList();
      expect(opacitiesAfter, [0.0, 1.0, 0.0]);
    });

    testWidgets('keeps captions hidden when showCardName is false', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FocusedCardsView(
              pickedCards: picked,
              revealedSlotIndices: const {0, 1, 2},
              flipCompletedSlots: const {0, 1, 2},
              showCardName: false,
              isFocusing: false,
              onFocusComplete: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final opacities = tester
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .map((w) => w.opacity)
          .toList();
      expect(opacities, [0.0, 0.0, 0.0]);
    });
  });
}
