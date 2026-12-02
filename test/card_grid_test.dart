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
    test('calculateGridColumns returns 10..13 based on width', () {
      expect(calculateGridColumns(1280), 10);
      expect(calculateGridColumns(1359), 10);
      expect(calculateGridColumns(1360), 11);
      expect(calculateGridColumns(1560), 12);
      expect(calculateGridColumns(1780), 13);
      expect(calculateGridColumns(2560), 13);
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

    testWidgets('locks card taps while dealAnimation is active and isInputLocked is true', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      var taps = 0;
      final controller = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(milliseconds: 500),
      )..value = 0.5;
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CardGrid(
              deck: deck78,
              tableTilts: tilts78,
              pickedPositions: const {},
              isInputLocked: true,
              dealAnimation: controller,
              onCardTap: (_, _) => taps++,
            ),
          ),
        ),
      );

      await tester.tapAt(const Offset(200, 150));
      await tester.pump();
      expect(taps, 0);
      expect(deck78.length, AppConstants.totalCards);
    });
  });
}
