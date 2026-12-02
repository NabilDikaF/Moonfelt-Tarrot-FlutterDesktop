import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/logic/deck_service.dart';
import 'package:arcana_table/models/drawn_card.dart';
import 'package:arcana_table/widgets/card_grid.dart';

void main() {
  late List<DrawnCard> deck78;
  late List<double> tilts78;

  setUpAll(() {
    final cards = CardRepository.buildFallbackDeck();
    final deckService = DeckService();
    deck78 = deckService.shuffle(cards);
    tilts78 = deckService.generateTableTilts(cards.length);
  });

  group('CardGrid', () {
    test('calculateGridColumns returns 13 default at 1280 and scales down cleanly', () {
      expect(calculateGridColumns(800), AppConstants.gridMinColumns);
      expect(calculateGridColumns(950), 11);
      expect(calculateGridColumns(1100), 12);
      expect(calculateGridColumns(1280), AppConstants.gridTargetColumns);
      expect(calculateGridColumns(1920), AppConstants.gridTargetColumns);

      final metrics = CardGridLayoutMetrics.compute(
        maxWidth: 1280,
        cardCount: AppConstants.totalCards,
      );
      expect(metrics.columns, 13);
      expect(metrics.rowCount, 6);
      expect(metrics.cardWidth, greaterThan(60.0));
    });

    testWidgets('renders grid, allows scrolling, and ignores picked positions', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      final tappedPositions = <int>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CardGrid(
              deck: deck78,
              tableTilts: tilts78,
              pickedPositions: const {0},
              scrollController: scrollController,
              onCardTap: (pos, _) => tappedPositions.add(pos),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ada ListView lazy yang menampung 8 baris (78 kartu / 10 kolom = 8 baris).
      expect(find.byType(ListView), findsOneWidget);
      expect(scrollController.position.maxScrollExtent, greaterThan(0));

      // Uji scroll via pointer wheel.
      final center = tester.getCenter(find.byType(CardGrid));
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(pointer.hover(center));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 120)));
      await tester.pumpAndSettle();
      expect(scrollController.offset, greaterThan(0));

      // Posisi 0 berupa siluet redup dan tidak memicu onCardTap.
      scrollController.jumpTo(0);
      await tester.pumpAndSettle();
      expect(tappedPositions, isEmpty);
    });

    testWidgets(
      'locks card taps when isDealing is true and respects hiddenPositionsDuringDeal',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        var taps = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CardGrid(
                deck: deck78,
                tableTilts: tilts78,
                pickedPositions: const {},
                isDealing: true,
                hiddenPositionsDuringDeal: const {0},
                onCardTap: (_, _) => taps++,
              ),
            ),
          ),
        );

        await tester.pump();
        final visibilities = tester
            .widgetList<Visibility>(find.byType(Visibility))
            .toList();
        expect(visibilities.first.visible, isFalse);
        expect(visibilities[1].visible, isTrue);

        await tester.tapAt(const Offset(200, 150));
        await tester.pump();
        expect(taps, 0);
        expect(deck78.length, AppConstants.totalCards);
      },
    );
  });
}
