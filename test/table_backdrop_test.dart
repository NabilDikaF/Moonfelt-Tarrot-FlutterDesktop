import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:arcana_table/widgets/table_backdrop.dart';

void main() {
  group('TableBackdrop', () {
    testWidgets('renders table image, vignette, corner ornaments, and child', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TableBackdrop(
              showCornerOrnaments: true,
              child: Center(child: Text('Meja')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Meja'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('falls back safely when table image asset is missing', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TableBackdrop(
              tableAssetPath: 'assets/table/missing_table.webp',
              child: Center(child: Text('Fallback')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fallback'), findsOneWidget);
    });
  });
}
