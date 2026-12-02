import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/widgets/shuffle_animation.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  group('ShuffleAnimation', () {
    testWidgets(
      'animates 28 cards across 5 phases (2400ms) and invokes onComplete once',
      (tester) async {
        var completions = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ShuffleAnimation(
                onComplete: () => completions++,
              ),
            ),
          ),
        );

        // 3 kartu alas + 28 kartu animasi (14 per sisi) = 31 TarotCardView.
        expect(AnimationConfig.shuffleDurationMs, 2400);
        expect(AnimationConfig.shuffleCardsPerSide, 14);
        expect(
          find.byType(TarotCardView),
          findsNWidgets(AnimationConfig.shuffleAnimatedCards + 3),
        );
        expect(completions, 0);

        // Lalui ke-5 fase bertahap untuk memastikan tidak ada assertion kurva di batas fase.
        for (final stepMs in [200, 400, 600, 600, 400]) {
          await tester.pump(Duration(milliseconds: stepMs));
          expect(completions, 0);
        }

        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(completions, 1);
      },
    );
  });
}
