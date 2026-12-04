import '../config/app_constants.dart';
import '../models/app_settings.dart';
import '../models/drawn_card.dart';
import '../models/tarot_card.dart';
import 'deck_service.dart';

enum ReadingPhase { shuffling, dealing, picking, focusing, revealing }

/// State murni untuk satu sesi pembacaan di meja tarot.
class ReadingState {
  static const Object _unset = Object();

  const ReadingState({
    required this.phase,
    required this.deck,
    required this.tableTilts,
    required this.targetCount,
    required this.pickedCards,
    required this.pickedPositions,
    required this.revealedSlotIndices,
    required this.readingGeneration,
    this.question = '',
    this.activeSlotIndex,
    this.lastRevealedSlotIndex,
  });

  factory ReadingState.initial({int targetCount = AppConstants.defaultCardCount}) {
    return ReadingState(
      phase: ReadingPhase.shuffling,
      deck: const [],
      tableTilts: const [],
      targetCount: AppSettings.clampCardCount(targetCount),
      pickedCards: const [],
      pickedPositions: const {},
      revealedSlotIndices: const {},
      readingGeneration: 0,
      question: '',
      activeSlotIndex: null,
      lastRevealedSlotIndex: null,
    );
  }

  final ReadingPhase phase;
  final List<DrawnCard> deck;
  final List<double> tableTilts;
  final int targetCount;
  final List<DrawnCard> pickedCards;
  final Set<int> pickedPositions;
  final Set<int> revealedSlotIndices;
  final int readingGeneration;
  final String question;
  final int? activeSlotIndex;
  final int? lastRevealedSlotIndex;

  bool get isInputLocked =>
      phase == ReadingPhase.shuffling || phase == ReadingPhase.dealing;

  bool get isSlotFull => pickedCards.length >= targetCount;

  bool get canReshuffle => !isInputLocked && deck.isNotEmpty;

  bool get allRevealed =>
      pickedCards.isNotEmpty &&
      revealedSlotIndices.length >= pickedCards.length;

  int? get nextUnrevealedSlotIndex {
    for (var i = 0; i < pickedCards.length; i++) {
      if (!revealedSlotIndices.contains(i)) {
        return i;
      }
    }
    return null;
  }

  ReadingState copyWith({
    ReadingPhase? phase,
    List<DrawnCard>? deck,
    List<double>? tableTilts,
    int? targetCount,
    List<DrawnCard>? pickedCards,
    Set<int>? pickedPositions,
    Set<int>? revealedSlotIndices,
    int? readingGeneration,
    String? question,
    Object? activeSlotIndex = _unset,
    Object? lastRevealedSlotIndex = _unset,
  }) {
    return ReadingState(
      phase: phase ?? this.phase,
      deck: deck ?? this.deck,
      tableTilts: tableTilts ?? this.tableTilts,
      targetCount: targetCount ?? this.targetCount,
      pickedCards: pickedCards ?? this.pickedCards,
      pickedPositions: pickedPositions ?? this.pickedPositions,
      revealedSlotIndices: revealedSlotIndices ?? this.revealedSlotIndices,
      readingGeneration: readingGeneration ?? this.readingGeneration,
      question: question ?? this.question,
      activeSlotIndex: identical(activeSlotIndex, _unset)
          ? this.activeSlotIndex
          : activeSlotIndex as int?,
      lastRevealedSlotIndex: identical(lastRevealedSlotIndex, _unset)
          ? this.lastRevealedSlotIndex
          : lastRevealedSlotIndex as int?,
    );
  }
}

/// Mesin state murni alur pembacaan (`shuffling` -> `dealing` -> `picking` ->
/// `focusing` -> `revealing`). Bebas dari import Flutter.
class ReadingController {
  ReadingController({DeckService? deckService})
    : _deckService = deckService ?? DeckService();

  final DeckService _deckService;

  ReadingState startReading(
    List<TarotCard> baseDeck, {
    required int targetCount,
    bool allowReversed = false,
    int previousGeneration = 0,
    double maxTiltDeg = 1.5,
    String question = '',
  }) {
    final shuffled = _deckService.shuffle(
      baseDeck,
      allowReversed: allowReversed,
    );
    final tilts = _deckService.generateTableTilts(
      shuffled.length,
      maxDeg: maxTiltDeg,
    );

    return ReadingState(
      phase: ReadingPhase.shuffling,
      deck: shuffled,
      tableTilts: tilts,
      targetCount: AppSettings.clampCardCount(targetCount),
      pickedCards: const [],
      pickedPositions: const {},
      revealedSlotIndices: const {},
      readingGeneration: previousGeneration + 1,
      question: question.trim(),
    );
  }

  ReadingState onShuffleComplete(ReadingState state) {
    if (state.phase != ReadingPhase.shuffling) return state;
    return state.copyWith(phase: ReadingPhase.dealing);
  }

  ReadingState onDealComplete(ReadingState state) {
    if (state.phase != ReadingPhase.dealing) return state;
    return state.copyWith(phase: ReadingPhase.picking);
  }

  ReadingState pickCard(ReadingState state, int tablePosition) {
    if (state.phase != ReadingPhase.picking || state.isSlotFull) {
      return state;
    }
    if (state.pickedPositions.contains(tablePosition)) {
      return state;
    }
    final matchIndex = state.deck.indexWhere(
      (entry) => entry.tablePosition == tablePosition,
    );
    if (matchIndex < 0) return state;

    final nextCards = List<DrawnCard>.unmodifiable([
      ...state.pickedCards,
      state.deck[matchIndex],
    ]);
    final nextPositions = Set<int>.unmodifiable({
      ...state.pickedPositions,
      tablePosition,
    });

    return state.copyWith(
      pickedCards: nextCards,
      pickedPositions: nextPositions,
    );
  }

  ReadingState pickRandomRemaining(ReadingState state) {
    if (state.phase != ReadingPhase.picking || state.isSlotFull) {
      return state;
    }
    final additions = _deckService.pickRandomRemaining(
      deck: state.deck,
      pickedPositions: state.pickedPositions,
      targetCount: state.targetCount,
    );
    if (additions.isEmpty) return state;

    final nextCards = List<DrawnCard>.unmodifiable([
      ...state.pickedCards,
      ...additions,
    ]);
    final nextPositions = Set<int>.unmodifiable({
      ...state.pickedPositions,
      for (final card in additions) card.tablePosition,
    });

    return state.copyWith(
      pickedCards: nextCards,
      pickedPositions: nextPositions,
    );
  }

  ReadingState beginFocusing(ReadingState state) {
    if (state.phase != ReadingPhase.picking || !state.isSlotFull) {
      return state;
    }
    return state.copyWith(phase: ReadingPhase.focusing);
  }

  ReadingState onFocusComplete(ReadingState state) {
    if (state.phase != ReadingPhase.focusing) return state;
    return state.copyWith(phase: ReadingPhase.revealing);
  }

  ReadingState revealNext(ReadingState state) {
    if (state.phase != ReadingPhase.revealing) return state;
    final nextIndex = state.nextUnrevealedSlotIndex;
    if (nextIndex == null) return state;
    return revealAt(state, nextIndex);
  }

  ReadingState revealAt(ReadingState state, int slotIndex) {
    if (state.phase != ReadingPhase.revealing) return state;
    if (slotIndex < 0 || slotIndex >= state.pickedCards.length) return state;
    if (state.revealedSlotIndices.contains(slotIndex)) return state;

    return state.copyWith(
      revealedSlotIndices: Set<int>.unmodifiable({
        ...state.revealedSlotIndices,
        slotIndex,
      }),
      activeSlotIndex: slotIndex,
      lastRevealedSlotIndex: slotIndex,
    );
  }

  ReadingState selectActiveSlot(ReadingState state, int slotIndex) {
    if (state.phase != ReadingPhase.revealing) return state;
    if (!state.revealedSlotIndices.contains(slotIndex)) return state;
    return state.copyWith(activeSlotIndex: slotIndex);
  }

  ReadingState syncActiveToLastRevealed(ReadingState state) {
    if (state.lastRevealedSlotIndex == null) return state;
    return state.copyWith(activeSlotIndex: state.lastRevealedSlotIndex);
  }

  ReadingState reshuffle(
    ReadingState state,
    List<TarotCard> baseDeck, {
    required int targetCount,
    bool allowReversed = false,
    double maxTiltDeg = 1.5,
  }) {
    if (state.isInputLocked) {
      return state;
    }
    return startReading(
      baseDeck,
      targetCount: targetCount,
      allowReversed: allowReversed,
      previousGeneration: state.readingGeneration,
      maxTiltDeg: maxTiltDeg,
      question: '',
    );
  }
}
