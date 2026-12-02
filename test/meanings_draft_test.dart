import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';

void main() {
  group('meanings_id.json Major Arcana draft (2.1a)', () {
    test('contains 22 valid neutral-reflective Major Arcana entries', () {
      final cardsRaw = File(AppConstants.cardsJsonAsset).readAsStringSync();
      final allCards = CardRepository.parseAndValidate(cardsRaw);
      final majorCards = {
        for (final card in allCards.where((c) => c.suit == 'major'))
          card.id: card,
      };
      expect(majorCards.length, 22);

      final meaningsRaw = File('assets/data/meanings_id.json').readAsStringSync();
      final decoded = jsonDecode(meaningsRaw) as Map<String, dynamic>;
      expect(decoded['language'], 'id');

      final cardsMap = decoded['cards'] as Map<String, dynamic>;
      expect(cardsMap.length, 22);
      expect(cardsMap.keys.toSet(), majorCards.keys.toSet());

      final forbiddenPronouns = RegExp(
        r'\b(kamu|anda|kamumu)\b',
        caseSensitive: false,
      );

      const sampleIds = {
        'major_00',
        'major_06',
        'major_13',
        'major_15',
        'major_16',
      };

      for (final entry in cardsMap.entries) {
        final item = entry.value as Map<String, dynamic>;
        final card = majorCards[entry.key]!;
        expect(item['name'], card.nameEn);

        final keywords = List<String>.from(item['keywords'] as List<dynamic>);
        expect(keywords.length, inInclusiveRange(2, 4));

        final upright = item['upright'] as String;
        final sentences = upright
            .split('.')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        expect(sentences.length, inInclusiveRange(1, 3));
        expect(forbiddenPronouns.hasMatch(upright), isFalse);
        expect(item['reversed'], isNull);

        if (sampleIds.contains(entry.key)) {
          final words = upright
              .trim()
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .toList();
          expect(sentences.length, inInclusiveRange(1, 2));
          expect(words.length, inInclusiveRange(30, 40));
          expect(upright.startsWith('Kartu ini'), isFalse);
        }
      }

      final tower = cardsMap['major_16'] as Map<String, dynamic>;
      expect(
        List<String>.from(tower['keywords'] as List<dynamic>),
        contains('pengungkapan'),
      );
    });
  });
}
