import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logic/card_repository.dart';
import '../logic/deck_service.dart';
import '../models/app_settings.dart';
import '../services/settings_service.dart';
import '../services/window_service.dart';

enum AppScreen { menu, settings, table }

final settingsServiceProvider = Provider<SettingsService>(
  (ref) => SettingsService(),
);

final windowServiceProvider = Provider<WindowService>((ref) {
  final service = WindowService();
  ref.onDispose(service.dispose);
  return service;
});

final cardRepositoryProvider = Provider<CardRepository>(
  (ref) => CardRepository(loadAssetString: rootBundle.loadString),
);

final deckServiceProvider = Provider<DeckService>((ref) => DeckService());

final deckLoadProvider = FutureProvider<CardLoadResult>(
  (ref) => ref.watch(cardRepositoryProvider).loadCards(),
);

final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialSettingsProvider);

  Future<void> setShowMeaning(bool value) async {
    state = state.copyWith(showMeaning: value);
    await ref.read(settingsServiceProvider).save(state);
  }

  Future<void> setCardCount(int count) async {
    state = state.copyWith(cardCount: count);
    await ref.read(settingsServiceProvider).save(state);
  }

  Future<void> setShowCardName(bool value) async {
    state = state.copyWith(showCardName: value);
    await ref.read(settingsServiceProvider).save(state);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class ActiveScreenNotifier extends Notifier<AppScreen> {
  @override
  AppScreen build() => AppScreen.menu;

  void goTo(AppScreen screen) {
    state = screen;
  }
}

final activeScreenProvider = NotifierProvider<ActiveScreenNotifier, AppScreen>(
  ActiveScreenNotifier.new,
);
