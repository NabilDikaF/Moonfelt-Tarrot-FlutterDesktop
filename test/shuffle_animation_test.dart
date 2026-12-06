import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/config/app_theme.dart';
import 'package:arcana_table/widgets/deck_stack_view.dart';
import 'package:arcana_table/widgets/shuffle_animation.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  group('ShuffleAnimation', () {
    test(
      'phase transitions including exit have zero dead gaps > 100ms and shuffle <= 2400ms',
      () {
        final windows = buildShufflePhaseWindows();
        expect(windows.length, 6);
        expect(windows.first.startMs, 0);
        expect(windows.last.phase, ShufflePhaseId.exit);
        expect(AnimationConfig.shuffleDurationMs, lessThanOrEqualTo(2400));

        for (var i = 1; i < windows.length; i++) {
          final gap = windows[i].startMs - windows[i - 1].endMs;
          expect(gap, lessThanOrEqualTo(100));
        }

        final square = windows[3];
        final finalCut = windows[4];
        final exit = windows[5];
        expect(
          finalCut.startMs,
          square.endMs - AnimationConfig.shuffleSquareFinalCutOverlapMs,
        );
        expect(
          exit.startMs,
          finalCut.endMs - AnimationConfig.shuffleExitOverlapMs,
        );
        expect(finalCut.endMs, lessThanOrEqualTo(2400));
      },
    );

    test(
      'deck edge colors are cool indigo without warm/brown tones and divider is every 3rd layer',
      () {
        for (final c in const [
          AppTheme.deckEdgeBottomFill,
          AppTheme.deckEdgeTopFill,
          AppTheme.deckEdgeLine,
        ]) {
          expect(c.b, greaterThan(c.r));
        }
        expect(AppTheme.deckEdgeLine.a, lessThanOrEqualTo(0.16));
        expect(AnimationConfig.shuffleStackEdgeLineStep, 3);
      },
    );

    test(
      'config keeps flying riffle card rotation <= 2 deg and flight >= 200ms',
      () {
        expect(AnimationConfig.shuffleJitterMaxDeg, lessThanOrEqualTo(2.0));
        expect(
          AnimationConfig.shuffleRiffleMaxCardRotDeg,
          lessThanOrEqualTo(2.0),
        );
        expect(AnimationConfig.shuffleRiffleCardFlightMs, greaterThanOrEqualTo(200));
        expect(AnimationConfig.shuffleCutAngleDeg, 8.0);
        expect(AnimationConfig.shuffleRiffleArcHeightPx, 14.0);
        expect(AnimationConfig.shuffleRiffleInterleaveOffsetPx, 1.5);
      },
    );

    test(
      'riffle caps concurrent flying cards <= 4 and moves thickness smoothly',
      () {
        final start = computeShuffleRiffleCounts(0);
        expect(start.leftLayers, 6);
        expect(start.rightLayers, 6);
        expect(start.centerLayers, 0);

        for (
          var ms = 0;
          ms <= AnimationConfig.shuffleRiffleDurationMs;
          ms += 10
        ) {
          final counts = computeShuffleRiffleCounts(ms.toDouble());
          expect(
            counts.airborneCount,
            lessThanOrEqualTo(AnimationConfig.shuffleRiffleMaxConcurrentCards),
          );
        }

        final end = computeShuffleRiffleCounts(
          AnimationConfig.shuffleRiffleDurationMs.toDouble(),
        );
        expect(end.leftLayers, 0);
        expect(end.rightLayers, 0);
        expect(end.centerLayers, AnimationConfig.shuffleStackLayers);
      },
    );

    test('shared card shadow stays soft (<= 35% opacity) and grows with elevation', () {
      final low = AppTheme.cardShadowsForElevation(0.0);
      final mid = AppTheme.cardShadowsForElevation(0.5);
      final high = AppTheme.cardShadowsForElevation(1.0);

      expect(low.length, 1);
      expect(mid.length, 1);
      expect(high.length, 1);
      expect(low.first.color.a, lessThanOrEqualTo(0.355));
      expect(mid.first.color.a, lessThanOrEqualTo(0.355));
      expect(high.first.color.a, lessThanOrEqualTo(0.355));
      expect(high.first.blurRadius, greaterThan(low.first.blurRadius));
      expect(high.first.offset.dy, greaterThan(low.first.offset.dy));
    });

    testWidgets(
      'uses DeckStackView layers (not 78 widgets) across 5 phases and completes once',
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

        expect(find.byType(DeckStackView), findsWidgets);
        expect(completions, 0);

        for (final stepMs in [150, 300, 450, 450, 400, 350]) {
          await tester.pump(Duration(milliseconds: stepMs));
          expect(
            tester.widgetList<TarotCardView>(find.byType(TarotCardView)).length,
            lessThanOrEqualTo(10),
          );
          expect(completions, 0);
        }

        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(completions, 1);
      },
    );

    testWidgets('disposes cleanly without ticker leak when cancelled mid-shuffle', (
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

      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pumpAndSettle();

      expect(completions, 0);
    });
  });
}
