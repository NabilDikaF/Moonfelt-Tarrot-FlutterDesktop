import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';

void main() {
  group('CardRepository', () {
    test('loads all 78 cards from cards.json and verifies all image files exist', () async {
      final repo = CardRepository(
        loadAssetString: (path) => File(path).readAsString(),
      );

      final result = await repo.loadCards();

      expect(result.isFallback, isFalse);
      expect(result.errorMessage, isNull);
      expect(result.cards.length, AppConstants.totalCards);
      expect(result.cards.map((c) => c.id).toSet().length, AppConstants.totalCards);

      // Verifikasi seluruh 78 gambar depan serta punggung kartu benar-benar ada di disk.
      expect(File(AppConstants.cardBackAsset).existsSync(), isTrue);
      for (final card in result.cards) {
        expect(
          File(card.image).existsSync(),
          isTrue,
          reason: 'Gambar kartu hilang untuk ${card.id}: ${card.image}',
        );
      }
    });

    test('falls back safely when JSON is malformed', () async {
      final repo = CardRepository(
        loadAssetString: (_) async => '{not valid json',
      );

      final result = await repo.loadCards();

      expect(result.isFallback, isTrue);
      expect(result.errorMessage, isNotNull);
      expect(result.cards.length, AppConstants.totalCards);
      expect(result.cards.map((c) => c.id).toSet().length, AppConstants.totalCards);
    });

    test('falls back safely when JSON is not an array', () async {
      final repo = CardRepository(
        loadAssetString: (_) async => '{"id": "major_00"}',
      );

      final result = await repo.loadCards();

      expect(result.isFallback, isTrue);
      expect(result.cards.length, AppConstants.totalCards);
    });

    test('falls back safely when card count is less than 78', () async {
      final repo = CardRepository(
        loadAssetString: (_) async => jsonEncode([
          {
            'id': 'major_00',
            'suit': 'major',
            'number': 0,
            'name_en': 'The Fool',
            'image': 'assets/cards/front/major_00.webp',
          },
        ]),
      );

      final result = await repo.loadCards();

      expect(result.isFallback, isTrue);
      expect(result.errorMessage, contains('78'));
      expect(result.cards.length, AppConstants.totalCards);
    });

    test('falls back safely when duplicate card ids exist', () async {
      final raw = await File(AppConstants.cardsJsonAsset).readAsString();
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      list[1] = Map<String, dynamic>.from(list[0]);

      final repo = CardRepository(
        loadAssetString: (_) async => jsonEncode(list),
      );

      final result = await repo.loadCards();

      expect(result.isFallback, isTrue);
      expect(result.errorMessage, contains('duplikat'));
      expect(result.cards.length, AppConstants.totalCards);
    });

    test('falls back safely when loader throws exception', () async {
      final repo = CardRepository(
        loadAssetString: (_) => Future.error(StateError('File missing')),
      );

      final result = await repo.loadCards();

      expect(result.isFallback, isTrue);
      expect(result.errorMessage, contains('File missing'));
      expect(result.cards.length, AppConstants.totalCards);
    });
  });
}
