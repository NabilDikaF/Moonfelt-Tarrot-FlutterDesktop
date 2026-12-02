import 'dart:io';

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
import 'package:arcana_table/screens/question_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CardLoadResult preloadedDeck;

  setUpAll(() {
    final raw = File(AppConstants.cardsJsonAsset).readAsStringSync();
    preloadedDeck = CardLoadResult(cards: CardRepository.parseAndValidate(raw));
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    AppSettings initialSettings = const AppSettings(cardCount: 1),
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        initialSettingsProvider.overrideWithValue(initialSettings),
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
    return container;
  }

  group('QuestionScreen (2.8)', () {
    testWidgets('Lewati skips question and hides banner on focus/reveal', (
      tester,
    ) async {
      final container = await pumpApp(tester);

      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(find.text('Apa yang ingin kamu tanyakan?'), findsOneWidget);

      await tester.tap(find.text('Lewati'));
      await tester.pump();
      await tester.pump();
      await tester.pump(AnimationConfig.shuffleDuration);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pilih Acak'));
      await tester.pumpAndSettle();

      expect(container.read(readingProvider).question, isEmpty);
      expect(find.byKey(const Key('reading_question_banner')), findsNothing);
    });

    testWidgets(
      'shows typed question during focus/reveal, never persists it, and clears on R without returning to QuestionScreen',
      (tester) async {
        final container = await pumpApp(
          tester,
          initialSettings: const AppSettings(
            cardCount: 1,
            cleanMode: true,
            cleanModeDelaySec: 2,
          ),
        );

        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Apa fokus bulan ini?');
        await tester.tap(find.text('Mulai Baca'));
        await tester.pump();
        await tester.pump();
        await tester.pump(AnimationConfig.shuffleDuration);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tap(find.text('Pilih Acak'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pump(const Duration(milliseconds: 800));

        expect(container.read(readingProvider).phase, ReadingPhase.revealing);
        expect(find.text('"Apa fokus bulan ini?"'), findsOneWidget);

        // Mode bersih aktif -> setelah jeda 2 detik, banner pertanyaan tetap tampil.
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('"Apa fokus bulan ini?"'), findsOneWidget);

        // Pertanyaan tidak pernah disimpan ke SharedPreferences.
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getKeys(), isEmpty);

        // Kocok ulang (R) mengosongkan pertanyaan dan langsung masuk shuffling.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
        await tester.pump();

        expect(find.byType(QuestionScreen), findsNothing);
        expect(container.read(readingProvider).phase, ReadingPhase.shuffling);
        expect(container.read(readingProvider).question, isEmpty);

        // Esc membersihkan timer mode bersih sebelum tes berakhir.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump(const Duration(milliseconds: 200));
      },
    );

    testWidgets('Esc on QuestionScreen returns to main menu', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(QuestionScreen), findsNothing);
      expect(find.text('Play'), findsOneWidget);
    });
  });
}
