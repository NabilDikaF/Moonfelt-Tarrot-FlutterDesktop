import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/animation_config.dart';
import '../logic/card_repository.dart';
import '../logic/deck_service.dart';
import '../logic/meaning_repository.dart';
import '../logic/reading_controller.dart';
import '../models/app_settings.dart';
import '../models/tarot_card.dart';
import '../services/audio_service.dart';
import '../services/settings_service.dart';
import '../services/window_service.dart';

enum AppScreen { menu, settings, question, table }

final settingsServiceProvider = Provider<SettingsService>(
  (ref) => SettingsService(),
);

final windowServiceProvider = Provider<WindowService>((ref) {
  final service = WindowService();
  ref.onDispose(service.dispose);
  return service;
});

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = AudioService();
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

/// Memutar suara klik tombol UI sesuai setting SFX aktif.
void playUiClick(WidgetRef ref) {
  final settings = ref.read(settingsProvider);
  ref.read(audioServiceProvider).playClick(
    enabled: settings.sfxEnabled,
    volume: settings.sfxVolume,
  );
}

final cardRepositoryProvider = Provider<CardRepository>(
  (ref) => CardRepository(loadAssetString: rootBundle.loadString),
);

final deckServiceProvider = Provider<DeckService>((ref) => DeckService());

final deckLoadProvider = FutureProvider<CardLoadResult>(
  (ref) => ref.watch(cardRepositoryProvider).loadCards(),
);

final meaningRepositoryProvider = Provider<MeaningRepository>(
  (ref) => MeaningRepository(loadAssetString: rootBundle.loadString),
);

final meaningsLoadProvider = FutureProvider<MeaningLoadResult>((ref) {
  final language = ref.watch(settingsProvider.select((s) => s.language));
  return ref.watch(meaningRepositoryProvider).loadMeanings(language: language);
});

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

  Future<void> setLanguage(String language) async {
    state = state.copyWith(language: language);
    await ref.read(settingsServiceProvider).save(state);
  }

  Future<void> setShowCardName(bool value) async {
    state = state.copyWith(showCardName: value);
    await ref.read(settingsServiceProvider).save(state);
  }

  Future<void> setAllowReversed(bool value) async {
    state = state.copyWith(allowReversed: value);
    await ref.read(settingsServiceProvider).save(state);
  }

  Future<void> setCleanMode(bool value) async {
    state = state.copyWith(cleanMode: value);
    await ref.read(settingsServiceProvider).save(state);
  }

  Future<void> setCleanModeDelaySec(int seconds) async {
    state = state.copyWith(cleanModeDelaySec: seconds);
    await ref.read(settingsServiceProvider).save(state);
  }

  Future<void> setSfxEnabled(bool value) async {
    state = state.copyWith(sfxEnabled: value);
    await ref.read(settingsServiceProvider).save(state);
  }

  Future<void> setSfxVolume(double value) async {
    state = state.copyWith(sfxVolume: value);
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

final readingControllerProvider = Provider<ReadingController>(
  (ref) => ReadingController(deckService: ref.watch(deckServiceProvider)),
);

class ReadingNotifier extends Notifier<ReadingState> {
  ReadingController get _controller => ref.read(readingControllerProvider);
  String _pendingQuestion = '';

  @override
  ReadingState build() {
    final settings = ref.read(settingsProvider);
    return ReadingState.initial(targetCount: settings.cardCount);
  }

  void setPendingQuestion(String value) {
    _pendingQuestion = value.trim();
  }

  void startNewReading(List<TarotCard> baseDeck) {
    final settings = ref.read(settingsProvider);
    final question = _pendingQuestion;
    _pendingQuestion = '';
    state = _controller.startReading(
      baseDeck,
      targetCount: settings.cardCount,
      allowReversed: settings.allowReversed,
      previousGeneration: state.readingGeneration,
      maxTiltDeg: AnimationConfig.tableTiltDegMax,
      question: question,
    );
  }

  void onShuffleComplete() {
    state = _controller.onShuffleComplete(state);
  }

  void onDealComplete() {
    state = _controller.onDealComplete(state);
  }

  void pickCard(int tablePosition) {
    state = _controller.pickCard(state, tablePosition);
  }

  void pickRandomRemaining() {
    state = _controller.pickRandomRemaining(state);
  }

  void beginFocusing() {
    state = _controller.beginFocusing(state);
  }

  void onFocusComplete() {
    state = _controller.onFocusComplete(state);
  }

  void revealNext() {
    state = _controller.revealNext(state);
  }

  void revealAt(int slotIndex) {
    state = _controller.revealAt(state, slotIndex);
  }

  void selectActiveSlot(int slotIndex) {
    state = _controller.selectActiveSlot(state, slotIndex);
  }

  void syncActiveToLastRevealed() {
    state = _controller.syncActiveToLastRevealed(state);
  }

  void reshuffle(List<TarotCard> baseDeck) {
    final settings = ref.read(settingsProvider);
    _pendingQuestion = '';
    state = _controller.reshuffle(
      state,
      baseDeck,
      targetCount: settings.cardCount,
      allowReversed: settings.allowReversed,
      maxTiltDeg: AnimationConfig.tableTiltDegMax,
    );
  }

  void reset() {
    final settings = ref.read(settingsProvider);
    _pendingQuestion = '';
    state = ReadingState.initial(targetCount: settings.cardCount).copyWith(
      readingGeneration: state.readingGeneration,
      question: '',
    );
  }
}

final readingProvider = NotifierProvider<ReadingNotifier, ReadingState>(
  ReadingNotifier.new,
);

