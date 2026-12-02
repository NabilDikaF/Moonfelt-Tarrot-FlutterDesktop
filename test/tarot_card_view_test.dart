import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/models/tarot_card.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  const sampleCard = TarotCard(
    id: 'major_00',
    suit: 'major',
    number: 0,
    nameEn: 'The Fool',
    image: 'assets/cards/front/major_00.webp',
  );

  const missingCard = TarotCard(
    id: 'major_99',
    suit: 'major',
    number: 0,
    nameEn: 'Missing Arcana',
    image: 'assets/cards/front/does_not_exist.webp',
  );

  group('TarotCardView', () {
    testWidgets('renders face-down and flips to face-up calling onFlipComplete', (
      tester,
    ) async {
      var faceUp = false;
      var completed = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 140,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return TarotCardView(
                      card: sampleCard,
                      isFaceUp: faceUp,
                      onTap: () => setState(() => faceUp = true),
                      onFlipComplete: () => completed++,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(completed, 0);

      await tester.tap(find.byType(TarotCardView));
      await tester.pump();
      await tester.pump(AnimationConfig.flipDuration);
      await tester.pumpAndSettle();

      expect(completed, 1);
    });

    testWidgets('renders named placeholder when front image is missing', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 140,
                child: TarotCardView(
                  card: missingCard,
                  isFaceUp: true,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Missing Arcana'), findsOneWidget);
    });
  });
}
