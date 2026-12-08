import 'dart:io' as io;
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/logic/deck_service.dart';
import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/services/settings_service.dart';
import 'package:arcana_table/services/window_service.dart';
import 'package:arcana_table/widgets/app_button.dart';
import 'package:arcana_table/widgets/deal_animation_overlay.dart';
import 'package:arcana_table/widgets/shuffle_animation.dart';

// Hanya dipakai di integration test saat allowReversed=true agar pasti ada kartu terbalik.
class _TestReversedRandom implements math.Random {
  final math.Random _inner = math.Random(202603);
  int _boolCalls = 0;

  @override
  bool nextBool() => (_boolCalls++).isEven;

  @override
  double nextDouble() => _inner.nextDouble();

  @override
  int nextInt(int max) => _inner.nextInt(max);
}

Future<void> _pumpFramesFor(
  WidgetTester tester,
  Duration total, {
  Duration step = const Duration(milliseconds: 32),
}) async {
  var simulatedElapsed = Duration.zero;
  final deadline = DateTime.now().add(total + const Duration(seconds: 10));
  while (simulatedElapsed < total) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out pumping frames for ${total.inMilliseconds} ms');
    }
    await tester.pump(step);
    simulatedElapsed += step;
  }
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() predicate, {
  required String reason,
  Duration timeout = const Duration(seconds: 10),
  Duration step = const Duration(milliseconds: 50),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting: $reason');
    }
    await tester.pump(step);
  }
}

Future<void> _trySettle(
  WidgetTester tester, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 16),
    EnginePhase.sendSemanticsUpdate,
    timeout,
  );
}

const bool _autoExit = bool.fromEnvironment('UI_LOG_EXIT', defaultValue: false);
const bool _allowReversed = bool.fromEnvironment(
  'ALLOW_REVERSED',
  defaultValue: false,
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var testPassed = false;

  tearDownAll(() async {
    if (_autoExit) {
      io.stderr.writeln(
        testPassed ? 'UI_LOG_TEST_PASSED' : 'UI_LOG_TEST_FAILED',
      );
      await io.stderr.flush();
      io.exit(testPassed ? 0 : 1);
    }
  });

  testWidgets(
    'Meaning transition full Windows flow (allowReversed=$_allowReversed)',
    (tester) async {
      // Atur setting awal lewat service sebelum aplikasi dimulai.
      final prefs = await SharedPreferences.getInstance();
      final settingsService = SettingsService(prefsFactory: () async => prefs);
      await settingsService.save(
        const AppSettings(
          showMeaning: false,
          allowReversed: _allowReversed,
          cardCount: 7,
          cleanMode: false,
          showCardName: true,
          sfxEnabled: false,
        ),
      );

      final windowService = WindowService();
      await windowService.initialize();
      addTearDown(windowService.dispose);
      final initialSettings = await settingsService.load();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            windowServiceProvider.overrideWithValue(windowService),
            settingsServiceProvider.overrideWithValue(settingsService),
            initialSettingsProvider.overrideWithValue(initialSettings),
            if (_allowReversed)
              deckServiceProvider.overrideWithValue(
                DeckService(random: _TestReversedRandom()),
              ),
          ],
          child: const ArcanaTableApp(),
        ),
      );

      // MainMenuScreen memakai MenuOrnament.repeat() -> hindari pumpAndSettle.
      final playButton = find.byKey(const Key('menu_play_button'));
      await _pumpUntil(
        tester,
        () => playButton.evaluate().isNotEmpty,
        reason: 'menu_play_button should appear',
      );
      await _pumpFramesFor(tester, const Duration(milliseconds: 200));

      await tester.tap(playButton);
      final skipButton = find.byKey(const Key('question_skip_button'));
      await _pumpUntil(
        tester,
        () => skipButton.evaluate().isNotEmpty,
        reason: 'question_skip_button should appear',
        timeout: const Duration(seconds: 5),
      );
      await _pumpFramesFor(tester, const Duration(milliseconds: 100));

      await tester.tap(skipButton);
      final pickRandomButton = find.byKey(
        const Key('slotbar_pick_random_button'),
      );
      await _pumpUntil(
        tester,
        () =>
            find.byType(ShuffleAnimation).evaluate().isNotEmpty ||
            find.byType(DealAnimationOverlay).evaluate().isNotEmpty ||
            pickRandomButton.evaluate().isNotEmpty,
        reason: 'table screen should enter shuffle or deal',
      );

      // Kirim Space dan tunggu kocok selesai (~2220 ms), lalu lewati sebar dengan Space.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await _pumpUntil(
        tester,
        () => find.byType(ShuffleAnimation).evaluate().isEmpty,
        reason: 'ShuffleAnimation should complete',
        timeout: const Duration(seconds: 10),
        step: const Duration(milliseconds: 100),
      );

      if (find.byType(DealAnimationOverlay).evaluate().isNotEmpty) {
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await _pumpFramesFor(tester, const Duration(milliseconds: 150));
        if (find.byType(DealAnimationOverlay).evaluate().isNotEmpty) {
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
        }
        await _pumpUntil(
          tester,
          () => find.byType(DealAnimationOverlay).evaluate().isEmpty,
          reason: 'DealAnimationOverlay should finish on Space skip',
          timeout: const Duration(seconds: 6),
        );
      }

      await _pumpUntil(
        tester,
        () {
          if (pickRandomButton.evaluate().isEmpty) return false;
          final btn = tester.widget<AppButton>(pickRandomButton);
          return btn.onPressed != null;
        },
        reason: 'slotbar_pick_random_button should become enabled',
        timeout: const Duration(seconds: 5),
      );

      await tester.tap(pickRandomButton);

      final focusRow = find.byKey(const ValueKey('focus_row_layout'));
      await _pumpUntil(
        tester,
        () => focusRow.evaluate().isNotEmpty,
        reason: 'focus_row_layout should appear',
        timeout: const Duration(seconds: 8),
        step: const Duration(milliseconds: 32),
      );
      await _pumpFramesFor(tester, const Duration(milliseconds: 900));

      expect(find.byKey(const Key('reshuffle_button')), findsOneWidget);

      // Buka semua 7 kartu dengan Space.
      for (var i = 0; i < 7; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await _pumpFramesFor(tester, const Duration(milliseconds: 160));
      }
      await _pumpFramesFor(tester, const Duration(milliseconds: 800));

      final meaningToggle = find.byKey(const Key('meaning_toggle_button'));
      expect(meaningToggle, findsOneWidget);

      // Tekan ikon mata (arti ON) -> verifikasi panel arti tampil.
      await tester.tap(meaningToggle);
      await _pumpFramesFor(tester, const Duration(milliseconds: 450));
      expect(find.byKey(const Key('active_meaning_panel')), findsOneWidget);
      expect(find.byKey(const Key('split_mini_strip')), findsOneWidget);

      // Klik tiap kartu mini bergantian dan pastikan alur kartu terbalik terlewati sesuai mode.
      var sawReversedChip = false;
      var sawReversedFront = false;
      for (var i = 0; i < 7; i++) {
        final miniCard = find.byKey(ValueKey('mini_card_$i'));
        expect(miniCard, findsOneWidget);
        await tester.tap(miniCard);
        await _pumpFramesFor(tester, const Duration(milliseconds: 350));
        expect(find.byKey(const Key('active_meaning_panel')), findsOneWidget);
        if (find.byKey(const Key('meaning_reversed_chip')).evaluate().isNotEmpty) {
          sawReversedChip = true;
        }
        if (find
            .byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key as ValueKey<String>).value.startsWith(
                    'reversed_front_',
                  ),
            )
            .evaluate()
            .isNotEmpty) {
          sawReversedFront = true;
        }
      }
      if (_allowReversed) {
        expect(sawReversedChip, isTrue);
        expect(sawReversedFront, isTrue);
      } else {
        expect(sawReversedChip, isFalse);
        expect(sawReversedFront, isFalse);
      }

      // Tekan ikon mata sampai OFF lalu ON lagi.
      await tester.tap(meaningToggle);
      await _pumpFramesFor(tester, const Duration(milliseconds: 350));
      expect(find.byKey(const Key('active_meaning_panel')), findsNothing);

      await tester.tap(meaningToggle);
      await _pumpFramesFor(tester, const Duration(milliseconds: 450));
      expect(find.byKey(const Key('active_meaning_panel')), findsOneWidget);

      await _trySettle(tester, timeout: const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
      testPassed = true;
    },
  );
}
