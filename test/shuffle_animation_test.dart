import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/widgets/shuffle_animation.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  group('ShuffleAnimation', () {
    testWidgets('animates 14 top cards and invokes onComplete once after shuffleDuration', (
      tester,
    ) async {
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

      // 3 kartu alas + 14 kartu teratas yang dianimasikan = 17 TarotCardView.
      expect(
        find.byType(TarotCardView),
        findsNWidgets(AnimationConfig.shuffleAnimatedCards + 3),
      );
      expect(completions, 0);

      await tester.pump(AnimationConfig.shuffleDuration);
      await tester.pumpAndSettle();

      expect(completions, 1);
    });
  });
}
