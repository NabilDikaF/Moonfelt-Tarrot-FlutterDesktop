import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/config/app_theme.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/widgets/glass_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final jakarta = FontLoader(AppTheme.bodyFont)
      ..addFont(
        File('assets/fonts/PlusJakartaSans-Regular.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      )
      ..addFont(
        File('assets/fonts/PlusJakartaSans-Medium.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await jakarta.load();
  });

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

  group('Settings Credits Overlay (3.7 + V9)', () {
    for (final size in const [
      Size(1280, 720),
      Size(1280, 800),
      Size(1920, 1080),
    ]) {
      testWidgets(
        'displays structured labeled Kredit overlay with unbroken URLs, dialogScrim, and Esc hint at ${size.width.toInt()}x${size.height.toInt()}',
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

          // Buka panel Kredit -> tampil GlassPanel dengan scrim gelap sama seperti dialog keluar.
          await tester.tap(kreditBtn);
          await tester.pump();
          final overlay = find.byKey(const Key('credits_overlay'));
          expect(overlay, findsOneWidget);
          expect(find.byType(AlertDialog), findsNothing);

          final scrim = tester.widget<ColoredBox>(
            find.byKey(const Key('credits_scrim')),
          );
          expect(scrim.color, AppTheme.dialogScrim);

          final creditsPanelFinder = find.descendant(
            of: overlay,
            matching: find.byType(GlassPanel),
          );
          expect(creditsPanelFinder, findsOneWidget);
          final innerWidth =
              tester.getRect(creditsPanelFinder).width - AppTheme.spaceLg * 2;

          // Cek seluruh blok label + isi verbatim + URL utuh pada satu baris tanpa memisahkan "https://".
          for (var i = 0; i < AppConstants.assetCreditsEntries.length; i++) {
            final entry = AppConstants.assetCreditsEntries[i];
            expect(find.text(entry.label.toUpperCase()), findsOneWidget);

            if (entry.text.isNotEmpty) {
              final textKey = i == 0
                  ? const Key('settings_credits_text')
                  : Key('credits_entry_text_$i');
              final textWidget = tester.widget<SelectableText>(
                find.byKey(textKey),
              );
              expect(textWidget.data, entry.text);
            }

            if (entry.url != null) {
              final urlFinder = find.byKey(Key('credits_url_$i'));
              final urlWidget = tester.widget<SelectableText>(urlFinder);
              expect(urlWidget.data, entry.url);
              expect(urlWidget.maxLines, 1);

              final urlRect = tester.getRect(urlFinder);
              expect(urlRect.height, lessThanOrEqualTo(30.0));

              final painter = TextPainter(
                text: TextSpan(text: entry.url!, style: AppTheme.creditsUrlStyle),
                textDirection: TextDirection.ltr,
                maxLines: 1,
              )..layout();
              expect(
                painter.width,
                lessThanOrEqualTo(innerWidth),
                reason: 'URL ${entry.url} should fit in single line within panel',
              );
            }
          }

          expect(find.text('Tekan Esc untuk menutup'), findsOneWidget);

          final closeBtn = find.byKey(const Key('credits_close_button'));
          final closeRect = tester.getRect(closeBtn);
          expect(closeRect.bottom, lessThanOrEqualTo(size.height));
          expect(tester.takeException(), isNull);

          // Panel Kredit harus dapat di-scroll vertikal (terutama di 1280x720 dengan blok kredit panjang).
          final creditsScrollFinder = find.descendant(
            of: creditsPanelFinder,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is SingleChildScrollView &&
                  w.scrollDirection == Axis.vertical,
            ),
          );
          expect(creditsScrollFinder, findsOneWidget);
          final scrollableState = tester.state<ScrollableState>(
            find
                .descendant(
                  of: creditsScrollFinder,
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          if (scrollableState.position.maxScrollExtent > 0) {
            scrollableState.position.jumpTo(
              scrollableState.position.maxScrollExtent,
            );
            await tester.pump();
            expect(
              scrollableState.position.pixels,
              scrollableState.position.maxScrollExtent,
            );
            expect(
              tester.getRect(closeBtn).bottom,
              lessThanOrEqualTo(size.height),
            );
            expect(tester.takeException(), isNull);
            scrollableState.position.jumpTo(0.0);
            await tester.pump();
          }

          // Esc menutup panel Kredit dan TETAP berada di layar Setting (bukan kembali ke menu).
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();
          expect(overlay, findsNothing);
          expect(find.text('SETTING'), findsOneWidget);

          // Buka ulang, tap salah satu URL SelectableText, lalu Esc -> tetap menutup overlay tanpa keluar ke menu.
          await tester.tap(kreditBtn);
          await tester.pump();
          await tester.tap(find.byKey(const Key('credits_url_1')));
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();
          expect(overlay, findsNothing);
          expect(find.text('SETTING'), findsOneWidget);

          // Tutup lewat tombol Tutup juga menutup panel Kredit.
          await tester.tap(kreditBtn);
          await tester.pump();
          await tester.tap(closeBtn);
          await tester.pump();
          expect(overlay, findsNothing);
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
