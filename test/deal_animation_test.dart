import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/logic/deck_service.dart';
import 'package:arcana_table/models/drawn_card.dart';
import 'package:arcana_table/widgets/deal_animation_overlay.dart';

void main() {
  late List<DrawnCard> deck78;
  late List<double> tilts78;

  setUpAll(() {
    final cards = CardRepository.buildFallbackDeck();
    final deckService = DeckService();
    deck78 = deckService.shuffle(cards);
    tilts78 = deckService.generateTableTilts(cards.length);
  });

  group('DealAnimationOverlay', () {
    test('buildDealSchedule schedules visible viewport cards sequentially', () {
      final schedule = buildDealSchedule(
        viewportSize: const Size(1280, 720),
        deck: deck78,
        tableTilts: tilts78,
        random: math.Random(42),
      );

      expect(schedule.metrics.columns, 13);
      expect(schedule.plans, isNotEmpty);
      expect(schedule.plans.length, lessThan(deck78.length));
      expect(
        schedule.plans.first.startMs,
        AnimationConfig.dealDeckSlideDurationMs -
            AnimationConfig.dealFirstCardOverlapMs,
      );
      for (var i = 1; i < schedule.plans.length; i++) {
        expect(
          schedule.plans[i].startMs,
          greaterThan(schedule.plans[i - 1].startMs),
        );
      }
      expect(schedule.totalMs, lessThanOrEqualTo(3400));
    });

    testWidgets(
      'slides deck to top, lands visible cards incrementally, and completes once',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final landed = <int>[];
        var completions = 0;
        var skips = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DealAnimationOverlay(
                deck: deck78,
                tableTilts: tilts78,
                onCardsLanded: landed.addAll,
                onComplete: () => completions++,
                onSkip: () => skips++,
              ),
            ),
          ),
        );

        await tester.pump();
        expect(landed, isEmpty);
        expect(completions, 0);

        // Di pertengahan fase sebar (~1.4s), sebagian kartu sudah mendarat bertahap.
        await tester.pump(const Duration(milliseconds: 1400));
        expect(landed.length, greaterThan(0));
        expect(landed.length, lessThan(deck78.length));
        expect(completions, 0);

        await tester.pumpAndSettle();
        expect(completions, 1);
        expect(skips, 0);
      },
    );

    testWidgets('invokes onSkip immediately on tap without calling onComplete', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      var completions = 0;
      var skips = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DealAnimationOverlay(
              deck: deck78,
              tableTilts: tilts78,
              onCardsLanded: (_) {},
              onComplete: () => completions++,
              onSkip: () => skips++,
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(const Offset(640, 360));
      await tester.pump();

      expect(skips, 1);
      expect(completions, 0);
    });
  });
}
