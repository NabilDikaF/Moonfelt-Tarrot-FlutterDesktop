import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moonfelt/app.dart';

void main() {
  testWidgets('MoonfeltApp renders initial themed shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MoonfeltApp()));
    expect(find.text('MOONFELT'), findsOneWidget);
  });
}
