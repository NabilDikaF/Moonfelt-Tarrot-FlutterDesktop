import 'dart:io' as io;
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:moonfelt/app.dart';
import 'package:moonfelt/logic/deck_service.dart';
import 'package:moonfelt/models/app_settings.dart';
import 'package:moonfelt/providers/app_providers.dart';
import 'package:moonfelt/services/settings_service.dart';
import 'package:moonfelt/services/window_service.dart';
import 'package:moonfelt/widgets/app_button.dart';
import 'package:moonfelt/widgets/card_grid.dart';
import 'package:moonfelt/widgets/deal_animation_overlay.dart';
import 'package:moonfelt/widgets/shuffle_animation.dart';
import 'package:moonfelt/widgets/tarot_card_view.dart';

class _ProfileReversedRandom implements math.Random {
  final math.Random _inner = math.Random(202604);
  int _boolCalls = 0;

  @override
  bool nextBool() => (_boolCalls++).isEven;

  @override
  double nextDouble() => _inner.nextDouble();

  @override
  int nextInt(int max) => _inner.nextInt(max);
}

class _PhaseSamples {
  final List<double> buildMs = [];
  final List<double> rasterMs = [];
  final List<double> totalMs = [];
  int overBudgetCount = 0;

  void add(FrameTiming timing) {
    final b = timing.buildDuration.inMicroseconds / 1000.0;
    final r = timing.rasterDuration.inMicroseconds / 1000.0;
    final t = timing.totalSpan.inMicroseconds / 1000.0;
    buildMs.add(b);
    rasterMs.add(r);
    totalMs.add(t);
    if (t > 16.67) {
      overBudgetCount++;
    }
  }
}

double _percentile(List<double> sorted, double p) {
  if (sorted.isEmpty) return 0.0;
  final idx = ((sorted.length - 1) * p).round().clamp(0, sorted.length - 1);
  return sorted[idx];
}

Future<void> _pumpFramesFor(
  WidgetTester tester,
  Duration total, {
  Duration step = const Duration(milliseconds: 16),
}) async {
  var elapsed = Duration.zero;
  final deadline = DateTime.now().add(total + const Duration(seconds: 15));
  while (elapsed < total) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out pumping frames for ${total.inMilliseconds} ms');
    }
    await tester.pump(step);
    elapsed += step;
  }
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() predicate, {
  required String reason,
  Duration timeout = const Duration(seconds: 15),
  Duration step = const Duration(milliseconds: 16),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting: $reason');
    }
    await tester.pump(step);
  }
}

const bool _autoExit = bool.fromEnvironment('PERF_EXIT', defaultValue: false);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var testPassed = false;
  final phaseOrder = const [
    'shuffle',
    'deal',
    'scroll_grid',
    'focus',
    'meaning_transition',
  ];
  final samplesByPhase = <String, _PhaseSamples>{
    for (final p in phaseOrder) p: _PhaseSamples(),
  };

  tearDownAll(() async {
    for (final phase in phaseOrder) {
      final s = samplesByPhase[phase]!;
      final b = List<double>.from(s.buildMs)..sort();
      final r = List<double>.from(s.rasterMs)..sort();
      final t = List<double>.from(s.totalMs)..sort();
      io.stderr.writeln(
        'PERF_PHASE|$phase|frames=${t.length}'
        '|build_p50=${_percentile(b, 0.50).toStringAsFixed(2)}'
        '|build_p95=${_percentile(b, 0.95).toStringAsFixed(2)}'
        '|build_max=${(b.isEmpty ? 0.0 : b.last).toStringAsFixed(2)}'
        '|raster_p50=${_percentile(r, 0.50).toStringAsFixed(2)}'
        '|raster_p95=${_percentile(r, 0.95).toStringAsFixed(2)}'
        '|raster_max=${(r.isEmpty ? 0.0 : r.last).toStringAsFixed(2)}'
        '|total_p50=${_percentile(t, 0.50).toStringAsFixed(2)}'
        '|total_p95=${_percentile(t, 0.95).toStringAsFixed(2)}'
        '|total_max=${(t.isEmpty ? 0.0 : t.last).toStringAsFixed(2)}'
        '|over16ms=${s.overBudgetCount}',
      );
    }
    if (_autoExit) {
      io.stderr.writeln(testPassed ? 'PERF_TEST_PASSED' : 'PERF_TEST_FAILED');
      await io.stderr.flush();
      io.exit(testPassed ? 0 : 1);
    }
  });

  testWidgets('Profile performance across shuffle, deal, scroll_grid, focus, and meaning_transition (pointer-only)', (
    tester,
  ) async {
    String? activePhase;
    void onTimings(List<FrameTiming> timings) {
      final phase = activePhase;
      if (phase == null) return;
      final bucket = samplesByPhase[phase];
      if (bucket == null) return;
      for (final t in timings) {
        bucket.add(t);
      }
    }

    SchedulerBinding.instance.addTimingsCallback(onTimings);
    addTearDown(() => SchedulerBinding.instance.removeTimingsCallback(onTimings));

    final prefs = await SharedPreferences.getInstance();
    final settingsService = SettingsService(prefsFactory: () async => prefs);
    await settingsService.save(
      const AppSettings(
        showMeaning: false,
        allowReversed: true,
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
          deckServiceProvider.overrideWithValue(
            DeckService(random: _ProfileReversedRandom()),
          ),
        ],
        child: const MoonfeltApp(),
      ),
    );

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
    );
    await _pumpFramesFor(tester, const Duration(milliseconds: 100));

    await tester.tap(skipButton);

    // 1. Fase SHUFFLE (ukur frame alami tanpa skip).
    await _pumpUntil(
      tester,
      () => find.byType(ShuffleAnimation).evaluate().isNotEmpty,
      reason: 'ShuffleAnimation should start',
    );
    activePhase = 'shuffle';
    await _pumpUntil(
      tester,
      () => find.byType(ShuffleAnimation).evaluate().isEmpty,
      reason: 'ShuffleAnimation should finish',
    );
    await _pumpFramesFor(tester, const Duration(milliseconds: 150));

    // 2. Fase DEAL (ukur frame alami 78 kartu mendarat tanpa skip).
    activePhase = 'deal';
    final pickRandomButton = find.byKey(
      const Key('slotbar_pick_random_button'),
    );
    await _pumpUntil(
      tester,
      () =>
          find.byType(DealAnimationOverlay).evaluate().isEmpty &&
          pickRandomButton.evaluate().isNotEmpty &&
          tester.widget<AppButton>(pickRandomButton).onPressed != null,
      reason: 'DealAnimationOverlay should complete naturally',
    );
    await _pumpFramesFor(tester, const Duration(milliseconds: 200));

    // 3. Fase SCROLL GRID (scroll roda mouse ke bawah lalu kembali ke atas).
    activePhase = 'scroll_grid';
    final gridFinder = find.byType(CardGrid);
    expect(gridFinder, findsOneWidget);
    final gridCenter = tester.getCenter(gridFinder);
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(gridCenter));
    for (var i = 0; i < 6; i++) {
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 260)));
      await _pumpFramesFor(tester, const Duration(milliseconds: 128));
    }
    for (var i = 0; i < 6; i++) {
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, -260)));
      await _pumpFramesFor(tester, const Duration(milliseconds: 128));
    }
    await _pumpFramesFor(tester, const Duration(milliseconds: 200));

    // 4. Fase FOCUS (klik Pilih Acak -> fokus 7 kartu ke tengah).
    activePhase = 'focus';
    await tester.tap(pickRandomButton);
    final focusRow = find.byKey(const ValueKey('focus_row_layout'));
    await _pumpUntil(
      tester,
      () => focusRow.evaluate().isNotEmpty,
      reason: 'focus_row_layout should appear',
    );
    await _pumpFramesFor(tester, const Duration(milliseconds: 900));

    // Buka semua 7 kartu dengan TAP pointer (zero sendKeyEvent di mode profile!).
    activePhase = null;
    for (var i = 0; i < 7; i++) {
      final cardFinder = find
          .descendant(
            of: focusRow,
            matching: find.byType(TarotCardView),
          )
          .at(i);
      await tester.tap(cardFinder);
      await _pumpFramesFor(tester, const Duration(milliseconds: 160));
    }
    await _pumpFramesFor(tester, const Duration(milliseconds: 800));

    // 5. Fase MEANING TRANSITION (buka panel arti + pindah 7 kartu mini + toggle OFF/ON).
    activePhase = 'meaning_transition';
    final meaningToggle = find.byKey(const Key('meaning_toggle_button'));
    expect(meaningToggle, findsOneWidget);
    await tester.tap(meaningToggle);
    await _pumpFramesFor(tester, const Duration(milliseconds: 450));
    expect(find.byKey(const Key('active_meaning_panel')), findsOneWidget);

    for (var i = 0; i < 7; i++) {
      await tester.tap(find.byKey(ValueKey('mini_card_$i')));
      await _pumpFramesFor(tester, const Duration(milliseconds: 350));
    }

    await tester.tap(meaningToggle);
    await _pumpFramesFor(tester, const Duration(milliseconds: 350));
    await tester.tap(meaningToggle);
    await _pumpFramesFor(tester, const Duration(milliseconds: 450));

    // Tunggu callback FrameTiming terakhir selesai dikirim oleh engine.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
    await _pumpFramesFor(tester, const Duration(milliseconds: 100));
    activePhase = null;

    expect(tester.takeException(), isNull);
    testPassed = true;
  });
}
