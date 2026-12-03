import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/config/app_theme.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/logic/meaning_repository.dart';
import 'package:arcana_table/logic/reading_controller.dart';
import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/widgets/card_grid.dart';
import 'package:arcana_table/widgets/glass_panel.dart';
import 'package:arcana_table/widgets/tarot_card_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CardLoadResult preloadedDeck;
  late MeaningLoadResult preloadedMeaningsId;

  setUpAll(() {
    preloadedDeck = CardLoadResult(
      cards: CardRepository.parseAndValidate(
        File(AppConstants.cardsJsonAsset).readAsStringSync(),
      ),
    );
    preloadedMeaningsId = MeaningRepository.parseMeanings(
      File(AppConstants.meaningsIdAsset).readAsStringSync(),
      expectedLanguage: 'id',
    );
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    AppSettings initialSettings = const AppSettings(cardCount: 3),
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        initialSettingsProvider.overrideWithValue(initialSettings),
        deckLoadProvider.overrideWith((_) async => preloadedDeck),
        meaningsLoadProvider.overrideWith((_) async => preloadedMeaningsId),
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
    return container;
  }

  group('Table Back Button & Exit Confirmation (2.12)', () {
    testWidgets(
      'canceling mid-shuffle and mid-deal exits directly to main menu without leaked controllers',
      (tester) async {
        final container = await pumpApp(tester);

        // 1) Batalkan di tengah animasi kocok -> langsung ke menu utama tanpa dialog.
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();

        expect(container.read(readingProvider).phase, ReadingPhase.shuffling);
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.byKey(const Key('table_back_button')));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Play'), findsOneWidget);
        expect(find.byKey(const Key('exit_confirmation_overlay')), findsNothing);
        // Pastikan tidak ada setState atau controller bocor setelah meja ditutup.
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);

        // 2) Batalkan di tengah animasi sebar -> langsung ke menu utama tanpa dialog.
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();

        expect(container.read(readingProvider).phase, ReadingPhase.dealing);
        await tester.pump(const Duration(milliseconds: 400));

        await tester.tap(find.byKey(const Key('table_back_button')));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Play'), findsOneWidget);
        expect(find.byKey(const Key('exit_confirmation_overlay')), findsNothing);
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'respects corner clearance, exits directly when 0 cards picked, and confirms via GlassPanel when cards picked',
      (tester) async {
        final container = await pumpApp(tester);

        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(container.read(readingProvider).phase, ReadingPhase.picking);
        final backRect = tester.getRect(
          find.byKey(const Key('table_back_button')),
        );
        final gridRect = tester.getRect(find.byType(CardGrid));
        expect(backRect.left, greaterThanOrEqualTo(AppTheme.tableCornerClearance));
        expect(backRect.bottom, lessThanOrEqualTo(gridRect.top));

        // 0 kartu terpilih: Esc langsung ke menu utama (bukan ke QuestionScreen).
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Play'), findsOneWidget);

        // Masuk lagi dan pilih 1 kartu -> Kembali harus memunculkan dialog GlassPanel.
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lewati'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        await tester.pumpAndSettle();

        final firstGridCard = find
            .descendant(
              of: find.byType(CardGrid),
              matching: find.byType(TarotCardView),
            )
            .first;
        await tester.tap(firstGridCard);
        await tester.pumpAndSettle();
        expect(container.read(readingProvider).pickedCards.length, 1);

        // Klik tombol Kembali -> tampil dialog GlassPanel (bukan AlertDialog Material).
        await tester.tap(find.byKey(const Key('table_back_button')));
        await tester.pump();
        expect(find.byKey(const Key('exit_confirmation_overlay')), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('exit_confirmation_overlay')),
            matching: find.byType(GlassPanel),
          ),
          findsOneWidget,
        );
        expect(
          find.text('Kembali ke menu? Pembacaan saat ini akan hilang.'),
          findsOneWidget,
        );

        // Batal menutup dialog dan menjaga kartu tetap terpilih.
        await tester.tap(find.byKey(const Key('exit_cancel_button')));
        await tester.pump();
        expect(find.byKey(const Key('exit_confirmation_overlay')), findsNothing);
        expect(container.read(readingProvider).pickedCards.length, 1);

        // Esc membuka dialog yang sama; Esc kedua menutupnya lagi.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(find.byKey(const Key('exit_confirmation_overlay')), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(find.byKey(const Key('exit_confirmation_overlay')), findsNothing);

        // Uji juga keluar di tengah animasi terbang kartu -> aman tanpa controller bocor.
        await tester.tap(find.text('Pilih Acak'));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(find.byKey(const Key('exit_confirmation_overlay')), findsOneWidget);

        await tester.tap(find.byKey(const Key('exit_confirm_button')));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Play'), findsOneWidget);
        expect(container.read(readingProvider).pickedCards, isEmpty);
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
