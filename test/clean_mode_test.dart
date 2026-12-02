import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/logic/reading_controller.dart';
import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/widgets/card_grid.dart';
import 'package:arcana_table/widgets/slot_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CardLoadResult preloadedDeck;

  setUpAll(() {
    final raw = File(AppConstants.cardsJsonAsset).readAsStringSync();
    preloadedDeck = CardLoadResult(cards: CardRepository.parseAndValidate(raw));
  });

  double opacityOf(WidgetTester tester, Key key) {
    return tester.widget<AnimatedOpacity>(find.byKey(key)).opacity;
  }

  group('Clean mode (2.9)', () {
    testWidgets(
      'auto-hides table chrome and cursor after delay and wakes on mouse move or key press',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final container = ProviderContainer(
          overrides: [
            initialSettingsProvider.overrideWithValue(
              const AppSettings(
                cleanMode: true,
                cleanModeDelaySec: 2,
                cardCount: 3,
              ),
            ),
            deckLoadProvider.overrideWith((_) async => preloadedDeck),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const ArcanaTableApp(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        // Menu tidak boleh menyembunyikan kursor atau UI saat idle.
        await tester.pump(const Duration(seconds: 3));
        expect(find.byKey(const Key('table_clean_cursor_region')), findsNothing);
        expect(find.text('Play'), findsOneWidget);

        // Masuk lewat layar pertanyaan -> meja -> lewati kocok & sebar agar berada di fase picking.
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump(const Duration(milliseconds: 350));

        expect(container.read(readingProvider).phase, ReadingPhase.picking);
        expect(opacityOf(tester, const Key('picking_hint_opacity')), 1.0);
        expect(opacityOf(tester, const Key('reshuffle_opacity')), 1.0);
        expect(opacityOf(tester, const Key('slotbar_counter_opacity')), 1.0);
        expect(opacityOf(tester, const Key('slotbar_random_opacity')), 1.0);

        // Setelah jeda 2 detik tanpa aktivitas: chrome & kursor tersembunyi, grid/slot tetap tampil.
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(milliseconds: 350));

        expect(opacityOf(tester, const Key('picking_hint_opacity')), 0.0);
        expect(opacityOf(tester, const Key('reshuffle_opacity')), 0.0);
        expect(opacityOf(tester, const Key('slotbar_counter_opacity')), 0.0);
        expect(opacityOf(tester, const Key('slotbar_random_opacity')), 0.0);
        expect(
          tester
              .widget<MouseRegion>(
                find.byKey(const Key('table_clean_cursor_region')),
              )
              .cursor,
          SystemMouseCursors.none,
        );
        expect(find.byType(CardGrid), findsOneWidget);
        expect(find.byType(SlotBar), findsOneWidget);

        // Gerak mouse memunculkan kembali seluruh UI & kursor.
        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        await gesture.addPointer(location: const Offset(200, 200));
        await gesture.moveTo(const Offset(360, 280));
        await tester.pump(const Duration(milliseconds: 350));

        expect(opacityOf(tester, const Key('picking_hint_opacity')), 1.0);
        expect(opacityOf(tester, const Key('reshuffle_opacity')), 1.0);
        expect(opacityOf(tester, const Key('slotbar_counter_opacity')), 1.0);
        expect(opacityOf(tester, const Key('slotbar_random_opacity')), 1.0);
        expect(
          tester
              .widget<MouseRegion>(
                find.byKey(const Key('table_clean_cursor_region')),
              )
              .cursor,
          MouseCursor.defer,
        );

        // Idle lagi -> sembunyi lagi -> bangun via tombol keyboard.
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(milliseconds: 350));
        expect(opacityOf(tester, const Key('reshuffle_opacity')), 0.0);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 350));
        expect(opacityOf(tester, const Key('reshuffle_opacity')), 1.0);

        // Keluar dengan Esc untuk membersihkan timer sebelum test berakhir.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump(const Duration(milliseconds: 200));
      },
    );
  });
}
