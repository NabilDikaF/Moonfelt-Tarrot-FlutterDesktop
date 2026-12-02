import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/widgets/app_button.dart';
import 'package:arcana_table/widgets/app_choice_chips.dart';
import 'package:arcana_table/widgets/app_toggle.dart';
import 'package:arcana_table/widgets/glass_panel.dart';

void main() {
  group('Custom Midnight Velvet widgets (V2)', () {
    testWidgets('GlassPanel renders BackdropFilter and child content', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GlassPanel(
              child: Text('Kaca'),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('Kaca'), findsOneWidget);
    });

    testWidgets('AppButton triggers callback when enabled and ignores when null', (
      tester,
    ) async {
      var taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppButton(
                  label: 'Play',
                  variant: AppButtonVariant.primary,
                  onPressed: () => taps++,
                ),
                const AppButton(
                  label: 'Disabled',
                  variant: AppButtonVariant.subtle,
                  onPressed: null,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Play'));
      await tester.tap(find.text('Disabled'));
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    testWidgets('AppToggle flips value on tap', (tester) async {
      var current = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return AppToggle(
                  value: current,
                  onChanged: (next) => setState(() => current = next),
                );
              },
            ),
          ),
        ),
      );

      expect(current, isFalse);
      await tester.tap(find.byType(AppToggle));
      await tester.pumpAndSettle();
      expect(current, isTrue);
    });

    testWidgets('AppChoiceChips selects clicked option', (tester) async {
      var selected = 7;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return AppChoiceChips<int>(
                  options: const [1, 2, 3, 4, 5, 6, 7],
                  selected: selected,
                  labelBuilder: (n) => '$n',
                  onSelected: (n) => setState(() => selected = n),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();
      expect(selected, 3);
    });
  });
}
