import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/widgets/slot_bar.dart';

void main() {
  group('SlotBar', () {
    List<GlobalKey> buildKeys(int count) =>
        List<GlobalKey>.generate(count, (_) => GlobalKey());

    testWidgets('displays n / N counter and triggers Pilih Acak when available', (
      tester,
    ) async {
      var randomClicks = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SlotBar(
                targetCount: 5,
                pickedCount: 2,
                slotKeys: buildKeys(5),
                incomingSlotIndices: const {},
                isInputLocked: false,
                onPickRandom: () => randomClicks++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('2 / 5'), findsOneWidget);
      expect(find.text('1'), findsNothing);
      expect(find.text('2'), findsNothing);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.text('Pilih Acak'));
      expect(randomClicks, 1);
    });

    testWidgets('disables Pilih Acak when slots are full or input is locked', (
      tester,
    ) async {
      var randomClicks = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SlotBar(
              targetCount: 3,
              pickedCount: 3,
              slotKeys: buildKeys(3),
              incomingSlotIndices: const {},
              isInputLocked: false,
              onPickRandom: () => randomClicks++,
            ),
          ),
        ),
      );

      expect(find.text('3 / 3'), findsOneWidget);
      await tester.tap(find.text('Pilih Acak'));
      expect(randomClicks, 0);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SlotBar(
              targetCount: 3,
              pickedCount: 0,
              slotKeys: buildKeys(3),
              incomingSlotIndices: const {},
              isInputLocked: true,
              onPickRandom: () => randomClicks++,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pilih Acak'));
      expect(randomClicks, 0);
    });
  });
}
