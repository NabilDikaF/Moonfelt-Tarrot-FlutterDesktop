import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/card_repository.dart';

void main() {
  group('meanings_id.json full 78-card validation (2.1a + 2.1b)', () {
    test('contains all 78 valid entries with style, repetition, and safety guardrails', () {
      final cardsRaw = File(AppConstants.cardsJsonAsset).readAsStringSync();
      final allCards = CardRepository.parseAndValidate(cardsRaw);
      final targetCards = {for (final card in allCards) card.id: card};
      expect(targetCards.length, AppConstants.totalCards);

      final meaningsRaw = File('assets/data/meanings_id.json').readAsStringSync();
      final decoded = jsonDecode(meaningsRaw) as Map<String, dynamic>;
      expect(decoded['language'], 'id');

      final cardsMap = decoded['cards'] as Map<String, dynamic>;
      expect(cardsMap.length, AppConstants.totalCards);
      expect(cardsMap.keys.toSet(), targetCards.keys.toSet());

      final forbiddenPronouns = RegExp(
        r'\b(kamu|anda|kamumu)\b',
        caseSensitive: false,
      );
      const trackedLimits = {
        'sering': 4,
        'kadang': 4,
        'mencerminkan': 4,
        'menggambarkan': 4,
        'pembawaan': 2,
      };
      final countsBySuit = <String, Map<String, int>>{};
      final minorStemLimits = {
        'tenang': RegExp(r'\b\w*tenang\w*\b'),
        'jernih': RegExp(r'\b\w*jernih\w*\b'),
      };
      final minorStemCountsBySuit = <String, Map<String, int>>{};

      for (final entry in cardsMap.entries) {
        final item = entry.value as Map<String, dynamic>;
        final card = targetCards[entry.key]!;
        expect(item['name'], card.nameEn);

        final keywords = List<String>.from(item['keywords'] as List<dynamic>);
        expect(keywords.length, inInclusiveRange(2, 4));

        final upright = item['upright'] as String;
        final sentences = upright
            .split('.')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        final words = upright
            .trim()
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .toList();
        expect(sentences.length, inInclusiveRange(1, 3));
        expect(
          words.length,
          inInclusiveRange(25, 45),
          reason: '${entry.key} has ${words.length} words',
        );
        expect(upright.startsWith('Kartu ini'), isFalse);
        expect(forbiddenPronouns.hasMatch(upright), isFalse);
        final reversed = item['reversed'];
        expect(
          reversed == null || (reversed is String && reversed.trim().isNotEmpty),
          isTrue,
        );

        final suitCounts = countsBySuit.putIfAbsent(
          card.suit,
          () => {for (final w in trackedLimits.keys) w: 0},
        );
        final lower = upright.toLowerCase();
        for (final tracked in trackedLimits.keys) {
          final matches = RegExp('\\b$tracked\\b').allMatches(lower).length;
          suitCounts[tracked] = suitCounts[tracked]! + matches;
        }
        if (card.suit != 'major') {
          final minorCounts = minorStemCountsBySuit.putIfAbsent(
            card.suit,
            () => {for (final stem in minorStemLimits.keys) stem: 0},
          );
          for (final stemEntry in minorStemLimits.entries) {
            minorCounts[stemEntry.key] =
                minorCounts[stemEntry.key]! +
                stemEntry.value.allMatches(lower).length;
          }
        }
      }

      for (final suitEntry in countsBySuit.entries) {
        for (final wordEntry in suitEntry.value.entries) {
          final maxAllowed = trackedLimits[wordEntry.key]!;
          expect(
            wordEntry.value,
            lessThanOrEqualTo(maxAllowed),
            reason:
                'Suit ${suitEntry.key} repeats "${wordEntry.key}" ${wordEntry.value} times (max $maxAllowed)',
          );
        }
      }

      for (final suitEntry in minorStemCountsBySuit.entries) {
        for (final stemEntry in suitEntry.value.entries) {
          expect(
            stemEntry.value,
            lessThanOrEqualTo(4),
            reason:
                'Minor suit ${suitEntry.key} repeats "${stemEntry.key}" derivatives ${stemEntry.value} times (max 4)',
          );
        }
      }

      final tower = cardsMap['major_16'] as Map<String, dynamic>;
      expect(
        List<String>.from(tower['keywords'] as List<dynamic>),
        contains('pengungkapan'),
      );

      final fiveOfCups = cardsMap['cups_05'] as Map<String, dynamic>;
      expect(
        (fiveOfCups['upright'] as String).toLowerCase(),
        contains('berdiri'),
      );

      final clinicalOrGraphic = RegExp(
        r'\b(depresi|trauma|gangguan|kematian|bunuh|darah)\b',
        caseSensitive: false,
      );
      for (final id in const [
        'swords_03',
        'swords_08',
        'swords_09',
        'swords_10',
      ]) {
        final text = (cardsMap[id] as Map<String, dynamic>)['upright'] as String;
        expect(clinicalOrGraphic.hasMatch(text), isFalse, reason: 'Check $id');
      }

      final sevenOfSwords =
          (cardsMap['swords_07'] as Map<String, dynamic>)['upright'] as String;
      expect(
        RegExp(r'\b(curi|mencuri|pencurian|tipu|menipu|penipuan)\b', caseSensitive: false)
            .hasMatch(sevenOfSwords),
        isFalse,
      );
    });
  });
}
