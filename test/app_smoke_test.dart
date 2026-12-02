import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/app.dart';

void main() {
  testWidgets('ArcanaTableApp renders initial themed shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ArcanaTableApp()));
    expect(find.text('ARCANA TABLE'), findsOneWidget);
  });
}
