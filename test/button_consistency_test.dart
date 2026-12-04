import 'dart:io';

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
import 'package:arcana_table/models/app_settings.dart';
import 'package:arcana_table/providers/app_providers.dart';
import 'package:arcana_table/widgets/app_back_button.dart';
import 'package:arcana_table/widgets/app_button.dart';
import 'package:arcana_table/widgets/app_choice_chips.dart';
import 'package:arcana_table/widgets/card_grid.dart';
import 'package:arcana_table/widgets/circular_reshuffle_button.dart';
import 'package:arcana_table/widgets/meaning_toggle_button.dart';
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

  Future<void> pumpApp(WidgetTester tester, Size viewportSize) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = viewportSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        initialSettingsProvider.overrideWithValue(
          const AppSettings(cardCount: 3),
        ),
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
  }

  group('V8 Button Consistency', () {
    for (final viewport in const [Size(1280, 720), Size(1920, 1080)]) {
      testWidgets(
        'verifies AppBackButton uniformity, button height scale, same-row heights, chip fonts, and Settings alignment at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (tester) async {
          await pumpApp(tester, viewport);

          // 1) Menu utama: semua tombol skala large (56 px).
          for (final label in const ['Play', 'Setting', 'Exit']) {
            final rect = tester.getRect(
              find.widgetWithText(AppButton, label),
            );
            expect(rect.height, AppTheme.buttonHeightLarge, reason: label);
          }
          expect(tester.takeException(), isNull);

          // 2) Setting: posisi & ukuran AppBackButton, rata atas panel, serta font chip seragam.
          await tester.tap(find.text('Setting'));
          await tester.pumpAndSettle();

          final settingsBackRect = tester.getRect(find.byType(AppBackButton));
          expect(settingsBackRect.height, AppTheme.buttonHeightSmall);
          expect(settingsBackRect.left, AppTheme.backButtonLeft);
          expect(settingsBackRect.top, AppTheme.backButtonTop);
          expect(settingsBackRect.width, lessThan(176.0));

          final mainPanelRect = tester.getRect(
            find.byKey(const Key('settings_main_panel')),
          );
          final keybindsPanelRect = tester.getRect(
            find.byKey(const Key('settings_keybinds_panel')),
          );
          expect(
            (mainPanelRect.top - keybindsPanelRect.top).abs(),
            lessThanOrEqualTo(0.5),
          );

          // Cek chip bahasa ("ID" terpilih vs "EN" tidak terpilih) dan jumlah kartu ("3" vs "7").
          final idChipText = tester.widget<Text>(
            find.descendant(
              of: find.byType(AppChoiceChips<String>),
              matching: find.text('ID'),
            ),
          );
          final enChipText = tester.widget<Text>(
            find.descendant(
              of: find.byType(AppChoiceChips<String>),
              matching: find.text('EN'),
            ),
          );
          expect(idChipText.style?.fontFamily, AppTheme.bodyFont);
          expect(enChipText.style?.fontFamily, AppTheme.bodyFont);
          expect(idChipText.style?.fontWeight, FontWeight.w600);
          expect(enChipText.style?.fontWeight, FontWeight.w600);
          expect(idChipText.style?.fontSize, enChipText.style?.fontSize);

          final chip3Text = tester.widget<Text>(
            find.descendant(
              of: find.byType(AppChoiceChips<int>),
              matching: find.text('3'),
            ),
          );
          final chip7Text = tester.widget<Text>(
            find.descendant(
              of: find.byType(AppChoiceChips<int>),
              matching: find.text('7'),
            ),
          );
          expect(chip3Text.style?.fontFamily, AppTheme.bodyFont);
          expect(chip7Text.style?.fontFamily, AppTheme.bodyFont);
          expect(chip3Text.style?.fontWeight, FontWeight.w600);
          expect(chip7Text.style?.fontWeight, FontWeight.w600);
          expect(chip3Text.style?.fontSize, chip7Text.style?.fontSize);

          final chip3Box = tester.getRect(
            find.ancestor(
              of: find.text('3'),
              matching: find.byType(AnimatedContainer),
            ).first,
          );
          final chip7Box = tester.getRect(
            find.ancestor(
              of: find.text('7'),
              matching: find.byType(AnimatedContainer),
            ).first,
          );
          expect(chip3Box.size, chip7Box.size);

          await tester.tap(find.byKey(const Key('settings_back_button')));
          await tester.pump(const Duration(milliseconds: 250));

          // 3) Layar Pertanyaan: AppBackButton identik + Mulai Baca & Lewati satu baris tinggi 44 px.
          await tester.tap(find.text('Play'));
          await tester.pumpAndSettle();

          final questionBackRect = tester.getRect(find.byType(AppBackButton));
          expect(questionBackRect, settingsBackRect);

          final startRect = tester.getRect(
            find.widgetWithText(AppButton, 'Mulai Baca'),
          );
          final skipRect = tester.getRect(
            find.widgetWithText(AppButton, 'Lewati'),
          );
          expect(startRect.height, AppTheme.buttonHeightMedium);
          expect(skipRect.height, AppTheme.buttonHeightMedium);
          expect(startRect.height, skipRect.height);

          // 4) Meja: AppBackButton identik, tombol bulat 40x40, Pilih Acak 40, dan dialog konfirmasi 44.
          await tester.tap(find.text('Lewati'));
          await tester.pump();
          await tester.pump();
          await tester.pump(AnimationConfig.shuffleDuration);
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump();
          await tester.pumpAndSettle();

          final tableBackRect = tester.getRect(find.byType(AppBackButton));
          expect(tableBackRect, settingsBackRect);

          final meaningRect = tester.getRect(find.byType(MeaningToggleButton));
          final reshuffleRect = tester.getRect(
            find.byType(CircularReshuffleButton),
          );
          expect(meaningRect.size, const Size(AppTheme.buttonHeightSmall, AppTheme.buttonHeightSmall));
          expect(reshuffleRect.size, const Size(AppTheme.buttonHeightSmall, AppTheme.buttonHeightSmall));
          expect(tableBackRect.height, meaningRect.height);
          expect(tableBackRect.height, reshuffleRect.height);

          final randomRect = tester.getRect(
            find.widgetWithText(AppButton, 'Pilih Acak'),
          );
          expect(randomRect.height, AppTheme.buttonHeightSmall);

          // Pilih 1 kartu -> buka dialog konfirmasi keluar.
          await tester.tap(
            find
                .descendant(
                  of: find.byType(CardGrid),
                  matching: find.byType(TarotCardView),
                )
                .first,
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('table_back_button')));
          await tester.pump();

          expect(find.text('Ya, kembali'), findsOneWidget);
          final cancelRect = tester.getRect(
            find.byKey(const Key('exit_cancel_button')),
          );
          final confirmRect = tester.getRect(
            find.byKey(const Key('exit_confirm_button')),
          );
          expect(cancelRect.height, AppTheme.buttonHeightMedium);
          expect(confirmRect.height, AppTheme.buttonHeightMedium);
          expect(cancelRect.height, confirmRect.height);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
