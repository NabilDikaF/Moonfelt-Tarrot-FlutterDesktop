import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:arcana_table/app.dart';
import 'package:arcana_table/config/animation_config.dart';
import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/services/settings_service.dart';
import 'package:arcana_table/services/window_service.dart';
import 'package:arcana_table/widgets/app_toggle.dart';

class _FakeWindowService extends WindowService {
  int toggleCount = 0;

  @override
  Future<bool> toggleFullScreen() async {
    toggleCount++;
    return toggleCount.isOdd;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget createTestApp({WindowService? windowService}) {
    return ProviderScope(
      overrides: [
        deckLoadProvider.overrideWith(
          (_) async => CardLoadResult(cards: CardRepository.buildFallbackDeck()),
        ),
        if (windowService != null)
          windowServiceProvider.overrideWithValue(windowService),
      ],
      child: const ArcanaTableApp(),
    );
  }

  group('MainMenuScreen and SettingsScreen', () {
    testWidgets('shows Play, Setting, Exit on main menu', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(createTestApp());
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('ARCANA TABLE'), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
      expect(find.text('Setting'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
    });

    testWidgets('navigates to Setting, saves changes, and returns via Esc', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(createTestApp());
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Setting'));
      await tester.pumpAndSettle();

      expect(find.text('SETTING'), findsOneWidget);
      expect(find.text('Teks arti tersedia mulai v0.2'), findsNothing);
      expect(
        find.text('Menampilkan panel arti di samping kartu saat dibuka'),
        findsOneWidget,
      );

      final toggles = find.byType(AppToggle);
      expect(toggles, findsNWidgets(5));
      // Nyalakan toggle showMeaning (0), Kartu Terbalik (2), dan Mode Bersih (3); biarkan Efek Suara (4) default ON.
      await tester.tap(toggles.first);
      await tester.pumpAndSettle();
      await tester.tap(toggles.at(2));
      await tester.pumpAndSettle();
      await tester.tap(toggles.at(3));
      await tester.pumpAndSettle();

      // Pilih bahasa EN, jumlah kartu = 3, dan naikkan jeda mode bersih 5 -> 6.
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byIcon(Icons.add));
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      final service = SettingsService();
      final saved = await service.load();
      expect(saved.showMeaning, isTrue);
      expect(saved.cardCount, 3);
      expect(saved.language, 'en');
      expect(saved.showCardName, isTrue);
      expect(saved.allowReversed, isTrue);
      expect(saved.cleanMode, isTrue);
      expect(saved.cleanModeDelaySec, 6);
      expect(saved.sfxEnabled, isTrue);
      expect(saved.sfxVolume, 0.5);

      // Esc kembali ke menu utama.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Play'), findsOneWidget);
    });

    testWidgets('fits all settings and renders horizontal chips at 1280x720', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestApp());
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Setting'));
      await tester.pumpAndSettle();

      const expectedTexts = [
        'Tampilkan Arti Kartu',
        'Menampilkan panel arti di samping kartu saat dibuka',
        'Bahasa Arti',
        'ID',
        'EN',
        'Jumlah Kartu Dipilih',
        'Tampilkan Nama Kartu',
        'Kartu Terbalik',
        'Mode Bersih',
        'Jeda Mode Bersih',
        '5 dtk',
        'Efek Suara',
        'Suara kocok, sebar, buka kartu, pilih kartu, dan klik tombol',
        'Volume Suara',
        '50%',
        'Tekan Esc untuk kembali ke menu utama.',
        'Kredit',
        'KEYBINDS',
        'Space',
        'R',
        'Esc',
        'F11',
        'Layar penuh (fullscreen)',
      ];
      for (final label in expectedTexts) {
        final finder = find.text(label);
        expect(finder, findsOneWidget);
        final rect = tester.getRect(finder);
        expect(rect.top, greaterThanOrEqualTo(0.0));
        expect(rect.bottom, lessThanOrEqualTo(720.0));
      }
      expect(
        find.textContaining(RegExp('musik', caseSensitive: false)),
        findsNothing,
      );

      final firstDy = tester.getRect(find.text('1')).center.dy;
      var prevRight = double.negativeInfinity;
      for (var n = 1; n <= 7; n++) {
        final rect = tester.getRect(find.text('$n'));
        expect((rect.center.dy - firstDy).abs(), lessThanOrEqualTo(1.0));
        expect(rect.left, greaterThan(prevRight));
        prevRight = rect.right;
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('F11 triggers toggleFullScreen on menu, setting, and table', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final fakeWindow = _FakeWindowService();
      await tester.pumpWidget(createTestApp(windowService: fakeWindow));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.sendKeyEvent(LogicalKeyboardKey.f11);
      await tester.pump();
      expect(fakeWindow.toggleCount, 1);

      await tester.tap(find.text('Setting'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f11);
      await tester.pump();
      expect(fakeWindow.toggleCount, 2);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lewati'));
      await tester.pump();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.f11);
      await tester.pump();
      expect(fakeWindow.toggleCount, 3);

      await tester.pump(AnimationConfig.shuffleDuration);
      await tester.pumpAndSettle();
    });
  });
}
