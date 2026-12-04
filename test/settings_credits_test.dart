import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/widgets/glass_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget createTestApp() {
    return ProviderScope(
      overrides: [
        deckLoadProvider.overrideWith(
          (_) async => CardLoadResult(cards: CardRepository.buildFallbackDeck()),
        ),
      ],
      child: const ArcanaTableApp(),
    );
  }

  group('Settings Credits Overlay (3.7)', () {
    for (final size in const [
      Size(1280, 720),
      Size(1280, 800),
      Size(1920, 1080),
    ]) {
      testWidgets(
        'displays Kredit button and scrollable SelectableText GlassPanel overlay without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          SharedPreferences.setMockInitialValues({});
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(createTestApp());
          await tester.pump(const Duration(milliseconds: 200));

          await tester.tap(find.text('Setting'));
          await tester.pumpAndSettle();

          final kreditBtn = find.byKey(const Key('settings_credits_button'));
          expect(kreditBtn, findsOneWidget);
          final btnRect = tester.getRect(kreditBtn);
          expect(btnRect.top, greaterThanOrEqualTo(0.0));
          expect(btnRect.bottom, lessThanOrEqualTo(size.height));
          expect(tester.takeException(), isNull);

          // Buka panel Kredit -> tampil GlassPanel dengan SelectableText dan tombol Tutup.
          await tester.tap(kreditBtn);
          await tester.pump();
          expect(find.byKey(const Key('credits_overlay')), findsOneWidget);
          expect(find.byType(AlertDialog), findsNothing);
          expect(
            find.descendant(
              of: find.byKey(const Key('credits_overlay')),
              matching: find.byType(GlassPanel),
            ),
            findsOneWidget,
          );
          final selectable = tester.widget<SelectableText>(
            find.byKey(const Key('settings_credits_text')),
          );
          expect(selectable.data, AppConstants.assetCreditsText);

          final closeBtn = find.byKey(const Key('credits_close_button'));
          final closeRect = tester.getRect(closeBtn);
          expect(closeRect.bottom, lessThanOrEqualTo(size.height));
          expect(tester.takeException(), isNull);

          // Esc menutup panel Kredit dan TETAP berada di layar Setting (bukan kembali ke menu).
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();
          expect(find.byKey(const Key('credits_overlay')), findsNothing);
          expect(find.text('SETTING'), findsOneWidget);

          // Buka ulang, tap teks SelectableText, lalu Esc -> tetap menutup overlay tanpa keluar ke menu.
          await tester.tap(kreditBtn);
          await tester.pump();
          await tester.tap(find.byKey(const Key('settings_credits_text')));
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();
          expect(find.byKey(const Key('credits_overlay')), findsNothing);
          expect(find.text('SETTING'), findsOneWidget);

          // Tutup lewat tombol Tutup juga menutup panel Kredit.
          await tester.tap(kreditBtn);
          await tester.pump();
          await tester.tap(closeBtn);
          await tester.pump();
          expect(find.byKey(const Key('credits_overlay')), findsNothing);
          expect(find.text('SETTING'), findsOneWidget);

          // Esc saat panel Kredit tertutup baru kembali ke menu utama.
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text('Play'), findsOneWidget);
        },
      );
    }
  });
}
