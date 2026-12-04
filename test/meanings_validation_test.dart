import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/validate_meanings.dart';

void main() {
  late List<CardMeta> cardsMeta;
  late Map<String, dynamic> validIdDoc;
  late Map<String, dynamic> validEnDoc;

  setUpAll(() {
    cardsMeta = parseCardsMeta(File('assets/data/cards.json').readAsStringSync());
    validIdDoc =
        jsonDecode(File('assets/data/meanings_id.json').readAsStringSync())
            as Map<String, dynamic>;
    validEnDoc =
        jsonDecode(File('assets/data/meanings_en.json').readAsStringSync())
            as Map<String, dynamic>;
  });

  Map<String, dynamic> cloneDoc(Map<String, dynamic> source) {
    return jsonDecode(jsonEncode(source)) as Map<String, dynamic>;
  }

  group('Meanings validation script (2.4)', () {
    test('validates all 78 cards in both meanings_id.json and meanings_en.json', () {
      final errors = validateMeaningsFiles();
      expect(errors, isEmpty);
    });

    test('rejects missing card ID and wrong card name', () {
      final brokenId = cloneDoc(validIdDoc);
      final cards = brokenId['cards'] as Map<String, dynamic>;
      cards.remove('major_00');
      final cup01 = cards['cups_01'] as Map<String, dynamic>;
      cup01['name'] = 'Wrong Name';

      final errors = validateMeaningsJson(
        rawJson: jsonEncode(brokenId),
        expectedLanguage: 'id',
        expectedCards: cardsMeta,
      );
      expect(errors.any((e) => e.contains('Missing card IDs: major_00')), isTrue);
      expect(errors.any((e) => e.contains('[id:cups_01] Name mismatch')), isTrue);
    });

    test('rejects invalid keyword count and EN second-person or "This card" opener', () {
      final brokenEn = cloneDoc(validEnDoc);
      final cards = brokenEn['cards'] as Map<String, dynamic>;
      final fool = cards['major_00'] as Map<String, dynamic>;
      fool['keywords'] = ['only one'];
      fool['upright'] =
          'This card shows you will step into a brand new day where your path opens immediately right before your eyes with certainty and clear grace.';

      final errors = validateMeaningsJson(
        rawJson: jsonEncode(brokenEn),
        expectedLanguage: 'en',
        expectedCards: cardsMeta,
      );
      expect(
        errors.any((e) => e.contains('[en:major_00] "keywords" must contain 2..4')),
        isTrue,
      );
      expect(
        errors.any((e) => e.contains('[en:major_00] Must not open with "This card"')),
        isTrue,
      );
      expect(
        errors.any((e) => e.contains('Forbidden second-person')),
        isTrue,
      );
    });

    test('rejects clinical terms on sensitive Swords and theft accusations on Seven of Swords (EN)', () {
      final brokenEn = cloneDoc(validEnDoc);
      final cards = brokenEn['cards'] as Map<String, dynamic>;
      final nine = cards['swords_09'] as Map<String, dynamic>;
      nine['upright'] =
          'In a dark bedroom, someone sits upright battling depression, trauma, and a heavy disorder while nine swords hang silently on the shaded wall behind.';
      final seven = cards['swords_07'] as Map<String, dynamic>;
      seven['upright'] =
          'A quiet figure walks away carrying five blades after stealing weapons from distant tents to commit fraud while others sleep unaware in camp.';

      final errors = validateMeaningsJson(
        rawJson: jsonEncode(brokenEn),
        expectedLanguage: 'en',
        expectedCards: cardsMeta,
      );
      expect(
        errors.any((e) => e.contains('[en:swords_09] Clinical or graphic')),
        isTrue,
      );
      expect(
        errors.any((e) => e.contains('[en:swords_07] Theft/fraud accusation')),
        isTrue,
      );
    });

    test('rejects "kamu" and Minor suit tenang derivative overuse (ID)', () {
      final brokenId = cloneDoc(validIdDoc);
      final cards = brokenId['cards'] as Map<String, dynamic>;
      for (final id in const [
        'wands_01',
        'wands_02',
        'wands_03',
        'wands_04',
        'wands_05',
      ]) {
        final item = cards[id] as Map<String, dynamic>;
        item['upright'] = '${item['upright']} Ketenangan menjaga langkah.';
      }
      final major01 = cards['major_01'] as Map<String, dynamic>;
      major01['upright'] =
          'Empat lambang elemen di meja menandakan kamu siap mengubah gagasan menjadi aksi nyata saat perhatian dipusatkan pada satu tujuan utama yang jelas.';

      final errors = validateMeaningsJson(
        rawJson: jsonEncode(brokenId),
        expectedLanguage: 'id',
        expectedCards: cardsMeta,
      );
      expect(
        errors.any((e) => e.contains('[id:major_01] Forbidden second-person')),
        isTrue,
      );
      expect(
        errors.any((e) => e.contains('[id:wands] Stem "tenang" repeated')),
        isTrue,
      );
    });

    test('enforces requireReversed flag and reversed similarity/length/safety guards', () {
      // Dengan requireReversed: true, reversed == null harus ditolak pada Gerbang Tahap 3.
      final missingRevErrors = validateMeaningsJson(
        rawJson: jsonEncode(validIdDoc),
        expectedLanguage: 'id',
        expectedCards: cardsMeta,
        requireReversed: true,
      );
      expect(
        missingRevErrors.any(
          (e) => e.contains('"reversed" must be non-null for Gerbang Tahap 3'),
        ),
        isTrue,
      );

      // Reversed yang valid & cukup berbeda harus lolos.
      final customId = cloneDoc(validIdDoc);
      final cards = customId['cards'] as Map<String, dynamic>;
      final fool = cards['major_00'] as Map<String, dynamic>;
      fool['reversed'] =
          'Keraguan kerap menahan lompatan pertama, atau justru mendorong keputusan yang diambil terlalu cepat tanpa menakar risiko. Memberi jeda sejenak membantu memilah mana dorongan tulus dan mana sikap tergesa.';

      final validRevErrors = validateMeaningsJson(
        rawJson: jsonEncode(customId),
        expectedLanguage: 'id',
        expectedCards: cardsMeta,
      );
      expect(validRevErrors, isEmpty);

      // Reversed dengan 4-gram identik dan Jaccard > 40% harus ditolak.
      fool['reversed'] =
          'Langkah ringan di bibir tebing menggambarkan awal baru yang diambil dengan rasa percaya sebelum seluruh jalannya terlihat, namun sikap tergesa tetap perlu diwaspadai.';
      final dupErrors = validateMeaningsJson(
        rawJson: jsonEncode(customId),
        expectedLanguage: 'id',
        expectedCards: cardsMeta,
      );
      expect(
        dupErrors.any((e) => e.contains('repeats upright 4-gram')),
        isTrue,
      );
      expect(
        dupErrors.any((e) => e.contains('Jaccard similarity')),
        isTrue,
      );

      // Reversed terlalu pendek (< 20 kata) atau mengandung "kamu" harus ditolak.
      fool['reversed'] = 'Langkah kamu tertahan sejenak.';
      final shortPronounErrors = validateMeaningsJson(
        rawJson: jsonEncode(customId),
        expectedLanguage: 'id',
        expectedCards: cardsMeta,
      );
      expect(
        shortPronounErrors.any((e) => e.contains('word count')),
        isTrue,
      );
      expect(
        shortPronounErrors.any((e) => e.contains('Forbidden second-person')),
        isTrue,
      );
    });
  });
}
