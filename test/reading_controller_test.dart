import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/logic/card_repository.dart';
import 'package:arcana_table/logic/deck_service.dart';
import 'package:arcana_table/logic/reading_controller.dart';

void main() {
  final baseDeck = CardRepository.buildFallbackDeck();

  group('ReadingController', () {
    test('follows state machine shuffling -> dealing -> picking -> focusing -> revealing', () {
      final controller = ReadingController();
      var state = controller.startReading(baseDeck, targetCount: 3);

      expect(state.phase, ReadingPhase.shuffling);
      expect(state.isInputLocked, isTrue);
      expect(state.canReshuffle, isFalse);

      // Input dikunci saat shuffling: pickCard dan reshuffle diabaikan.
      state = controller.pickCard(state, 0);
      expect(state.pickedCards, isEmpty);
      final ignoredReshuffle = controller.reshuffle(state, baseDeck, targetCount: 3);
      expect(ignoredReshuffle.readingGeneration, state.readingGeneration);

      state = controller.onShuffleComplete(state);
      expect(state.phase, ReadingPhase.dealing);
      expect(state.isInputLocked, isTrue);

      // Input dikunci saat dealing.
      state = controller.pickCard(state, 0);
      expect(state.pickedCards, isEmpty);

      state = controller.onDealComplete(state);
      expect(state.phase, ReadingPhase.picking);
      expect(state.isInputLocked, isFalse);
      expect(state.canReshuffle, isTrue);

      // Pilih 2 kartu manual, tidak bisa duplikat.
      state = controller.pickCard(state, 5);
      state = controller.pickCard(state, 5);
      state = controller.pickCard(state, 12);
      expect(state.pickedCards.length, 2);
      expect(state.isSlotFull, isFalse);

      // Pilih acak hanya mengisi sisa slot (1 kartu).
      state = controller.pickRandomRemaining(state);
      expect(state.pickedCards.length, 3);
      expect(state.isSlotFull, isTrue);
      expect(state.pickedPositions.length, 3);

      // Tidak bisa memilih melebihi targetCount.
      state = controller.pickCard(state, 20);
      expect(state.pickedCards.length, 3);

      state = controller.beginFocusing(state);
      expect(state.phase, ReadingPhase.focusing);

      state = controller.onFocusComplete(state);
      expect(state.phase, ReadingPhase.revealing);

      // Campur buka dengan klik bebas (index 1) dan Space (index 0, lalu 2).
      state = controller.revealAt(state, 1);
      expect(state.activeSlotIndex, 1);
      expect(state.lastRevealedSlotIndex, 1);
      expect(state.nextUnrevealedSlotIndex, 0);

      state = controller.revealNext(state);
      expect(state.revealedSlotIndices, {1, 0});
      expect(state.activeSlotIndex, 0);
      expect(state.lastRevealedSlotIndex, 0);
      expect(state.nextUnrevealedSlotIndex, 2);

      // Pilih kartu yang sudah terbuka mengganti activeSlotIndex tanpa mengubah lastRevealedSlotIndex.
      state = controller.selectActiveSlot(state, 1);
      expect(state.activeSlotIndex, 1);
      expect(state.lastRevealedSlotIndex, 0);

      // Memilih slot tertutup diabaikan.
      state = controller.selectActiveSlot(state, 2);
      expect(state.activeSlotIndex, 1);

      state = controller.syncActiveToLastRevealed(state);
      expect(state.activeSlotIndex, 0);

      state = controller.revealNext(state);
      expect(state.allRevealed, isTrue);
      expect(state.activeSlotIndex, 2);
      expect(state.lastRevealedSlotIndex, 2);
      expect(state.nextUnrevealedSlotIndex, isNull);
    });

    test('reshuffle resets picks, reveals, and applies updated targetCount', () {
      final controller = ReadingController();
      var state = controller.startReading(baseDeck, targetCount: 7);
      state = controller.onShuffleComplete(state);
      state = controller.onDealComplete(state);
      state = controller.pickCard(state, 0);

      state = controller.reshuffle(state, baseDeck, targetCount: 4);

      expect(state.phase, ReadingPhase.shuffling);
      expect(state.targetCount, 4);
      expect(state.pickedCards, isEmpty);
      expect(state.pickedPositions, isEmpty);
      expect(state.revealedSlotIndices, isEmpty);
      expect(state.readingGeneration, 2);
    });

    test('trims question on startReading and clears it on reshuffle', () {
      final controller = ReadingController();
      var state = controller.startReading(
        baseDeck,
        targetCount: 3,
        question: '  Arah karier?  ',
      );
      expect(state.question, 'Arah karier?');

      state = controller.onShuffleComplete(state);
      state = controller.onDealComplete(state);
      state = controller.reshuffle(state, baseDeck, targetCount: 3);

      expect(state.phase, ReadingPhase.shuffling);
      expect(state.question, isEmpty);
    });

    test('forwards allowReversed only when enabled and preserves orientation until reshuffle', () {
      final deterministicController = ReadingController(
        deckService: DeckService(random: Random(42)),
      );

      final uprightOnly = deterministicController.startReading(
        baseDeck,
        targetCount: 5,
        allowReversed: false,
      );
      expect(uprightOnly.deck.every((e) => !e.reversed), isTrue);

      var mixed = deterministicController.startReading(
        baseDeck,
        targetCount: 7,
        allowReversed: true,
      );
      expect(mixed.deck.any((e) => e.reversed), isTrue);
      expect(mixed.deck.any((e) => !e.reversed), isTrue);

      mixed = deterministicController.onShuffleComplete(mixed);
      mixed = deterministicController.onDealComplete(mixed);
      final targetPos = mixed.deck[3].tablePosition;
      final expectedReversed = mixed.deck[3].reversed;
      mixed = deterministicController.pickCard(mixed, targetPos);
      expect(mixed.pickedCards.single.reversed, expectedReversed);

      final turnedOff = deterministicController.reshuffle(
        mixed,
        baseDeck,
        targetCount: 5,
        allowReversed: false,
      );
      expect(turnedOff.deck.every((e) => !e.reversed), isTrue);
    });
  });
}
