import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/widgets/menu_ornament.dart';

void main() {
  group('MenuOrnament', () {
    testWidgets('renders CustomPaint and animates without errors', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: MenuOrnament(size: 320),
            ),
          ),
        ),
      );

      expect(find.byType(MenuOrnament), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MenuOrnament),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 15));
      expect(find.byType(MenuOrnament), findsOneWidget);
    });
  });
}
