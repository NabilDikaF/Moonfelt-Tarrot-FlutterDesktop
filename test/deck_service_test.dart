import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/logic/deck_service.dart';
import 'package:arcana_table/models/tarot_card.dart';

void main() {
  late List<TarotCard> deck78;
  late DeckService deckService;

  setUpAll(() async {
    final repo = CardRepository(
      loadAssetString: (path) => File(path).readAsString(),
    );
    final result = await repo.loadCards();
    deck78 = result.cards;
    deckService = DeckService();
  });

  group('DeckService', () {
    test('shuffle preserves all 78 unique cards and positions 0..77', () {
      final shuffled = deckService.shuffle(deck78);

      expect(shuffled.length, AppConstants.totalCards);
      expect(
        shuffled.map((e) => e.card.id).toSet().length,
        AppConstants.totalCards,
      );
      expect(
        shuffled.map((e) => e.tablePosition).toList(),
        List<int>.generate(AppConstants.totalCards, (i) => i),
      );
      expect(shuffled.every((e) => !e.reversed), isTrue);
    });

    test('statistical uniformity over 10000 shuffles (AC-6)', () {
      const trials = 10000;
      const n = AppConstants.totalCards;
      final idToIndex = <String, int>{
        for (var i = 0; i < n; i++) deck78[i].id: i,
      };
      final counts = List<List<int>>.generate(
        n,
        (_) => List<int>.filled(n, 0),
      );

      for (var t = 0; t < trials; t++) {
        final shuffled = deckService.shuffle(deck78);
        for (var pos = 0; pos < n; pos++) {
          final cardIdx = idToIndex[shuffled[pos].card.id]!;
          counts[cardIdx][pos]++;
        }
      }

      const expected = trials / n; // ~128.2
      var chiSquare = 0.0;
      var minCount = trials;
      var maxCount = 0;

      for (var c = 0; c < n; c++) {
        for (var pos = 0; pos < n; pos++) {
          final observed = counts[c][pos];
          if (observed < minCount) minCount = observed;
          if (observed > maxCount) maxCount = observed;
          final diff = observed - expected;
          chiSquare += (diff * diff) / expected;
        }
      }

      // df = (78 - 1)^2 = 5929; rentang wajar > 99.99% berada di [5200, 6700].
      expect(chiSquare, greaterThan(5200.0));
      expect(chiSquare, lessThan(6700.0));
      expect(minCount, greaterThanOrEqualTo(60));
      expect(maxCount, lessThanOrEqualTo(210));
    });

    test('pickRandomRemaining fills only remaining slots without duplicates', () {
      final shuffled = deckService.shuffle(deck78);
      final alreadyPicked = {0, 10, 42};

      final remaining = deckService.pickRandomRemaining(
        deck: shuffled,
        pickedPositions: alreadyPicked,
        targetCount: 7,
      );

      expect(remaining.length, 4);
      for (final drawn in remaining) {
        expect(alreadyPicked.contains(drawn.tablePosition), isFalse);
      }
      expect(remaining.map((e) => e.tablePosition).toSet().length, 4);
    });

    test('pickRandomRemaining returns empty when slots are already full', () {
      final shuffled = deckService.shuffle(deck78);
      final alreadyPicked = {0, 1, 2, 3, 4, 5, 6};

      final remaining = deckService.pickRandomRemaining(
        deck: shuffled,
        pickedPositions: alreadyPicked,
        targetCount: 7,
      );

      expect(remaining, isEmpty);
    });

    test('generateTableTilts produces bounded independent angles', () {
      final tilts = deckService.generateTableTilts(78, maxDeg: 1.5);
      expect(tilts.length, 78);
      expect(tilts.every((angle) => angle >= -1.5 && angle <= 1.5), isTrue);
    });

    test('shuffle with allowReversed produces ~50/50 orientation distribution', () {
      const trials = 200;
      var reversedCount = 0;
      const total = trials * AppConstants.totalCards;

      for (var t = 0; t < trials; t++) {
        final shuffled = deckService.shuffle(deck78, allowReversed: true);
        expect(
          shuffled.map((e) => e.card.id).toSet().length,
          AppConstants.totalCards,
        );
        reversedCount += shuffled.where((e) => e.reversed).length;
      }

      final ratio = reversedCount / total;
      expect(ratio, greaterThan(0.45));
      expect(ratio, lessThan(0.55));
    });
  });
}
