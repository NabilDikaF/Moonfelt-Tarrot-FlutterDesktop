import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/logic/meaning_repository.dart';
import 'package:arcana_table/models/tarot_card.dart';

void main() {
  const sampleCard = TarotCard(
    id: 'major_00',
    suit: 'major',
    number: 0,
    nameEn: 'The Fool',
    image: 'assets/cards/front/major_00.webp',
  );

  group('MeaningRepository (2.5)', () {
    test('loads all 78 meanings from real ID and EN JSON files', () async {
      final repo = MeaningRepository(
        loadAssetString: (path) => File(path).readAsString(),
      );

      final idResult = await repo.loadMeanings(language: 'id');
      final enResult = await repo.loadMeanings(language: 'en');

      expect(idResult.language, 'id');
      expect(idResult.isFallback, isFalse);
      expect(idResult.errorMessage, isNull);
      expect(idResult.meanings.length, AppConstants.totalCards);

      expect(enResult.language, 'en');
      expect(enResult.isFallback, isFalse);
      expect(enResult.errorMessage, isNull);
      expect(enResult.meanings.length, AppConstants.totalCards);

      final foolId = idResult.meaningFor('major_00');
      final foolEn = enResult.meaningFor('major_00');
      expect(foolId, isNotNull);
      expect(foolEn, isNotNull);
      expect(foolId!.upright, isNot(equals(foolEn!.upright)));
      expect(foolId.hasReversedText, isTrue);
      expect(foolId.textForOrientation(isReversed: true), foolId.reversed);
      expect(
        foolEn.textForOrientation(isReversed: true),
        foolEn.hasReversedText ? foolEn.reversed : foolEn.upright,
      );
    });

    test('switches localized name and meaning when language changes', () async {
      final repo = MeaningRepository(
        loadAssetString: (path) async {
          if (path == AppConstants.meaningsEnAsset) {
            return '''
            {
              "language": "en",
              "cards": {
                "major_00": {
                  "name": "The Fool (EN)",
                  "keywords": ["start", "trust"],
                  "upright": "English reflection text.",
                  "reversed": null
                }
              }
            }
            ''';
          }
          return '''
          {
            "language": "id",
            "cards": {
              "major_00": {
                "name": "The Fool (ID)",
                "keywords": ["awal", "percaya"],
                "upright": "Teks refleksi Indonesia.",
                "reversed": null
              }
            }
          }
          ''';
        },
      );

      final idResult = await repo.loadMeanings(language: 'id');
      final enResult = await repo.loadMeanings(language: 'en');

      expect(idResult.displayNameFor(sampleCard), 'The Fool (ID)');
      expect(idResult.meaningFor('major_00')?.upright, 'Teks refleksi Indonesia.');
      expect(enResult.displayNameFor(sampleCard), 'The Fool (EN)');
      expect(enResult.meaningFor('major_00')?.upright, 'English reflection text.');
    });

    test('falls back safely without throwing when asset is missing', () async {
      final repo = MeaningRepository(
        loadAssetString: (path) => Future.error(StateError('File missing: $path')),
      );

      final result = await repo.loadMeanings(language: 'en');

      expect(result.language, 'en');
      expect(result.isFallback, isTrue);
      expect(result.meanings, isEmpty);
      expect(result.errorMessage, contains('Gagal memuat arti kartu'));
      expect(result.meaningFor('major_00'), isNull);
      expect(result.displayNameFor(sampleCard), 'The Fool');
    });

    test('falls back safely without throwing when JSON is corrupted', () async {
      final repo = MeaningRepository(
        loadAssetString: (_) async => '{not valid json',
      );

      final result = await repo.loadMeanings(language: 'id');

      expect(result.language, 'id');
      expect(result.isFallback, isTrue);
      expect(result.meanings, isEmpty);
      expect(result.displayNameFor(sampleCard), 'The Fool');
    });

    test('retains valid cards and falls back cleanly on missing/malformed entries', () async {
      final repo = MeaningRepository(
        loadAssetString: (_) async => '''
        {
          "language": "id",
          "cards": {
            "major_00": {
              "name": "The Fool",
              "keywords": ["awal", "percaya"],
              "upright": "Teks valid.",
              "reversed": null
            },
            "major_01": {
              "name": "",
              "keywords": []
            }
          }
        }
        ''',
      );

      final result = await repo.loadMeanings(language: 'id');

      expect(result.isFallback, isFalse);
      expect(result.meaningFor('major_00')?.upright, 'Teks valid.');
      expect(result.meaningFor('major_01'), isNull);
      expect(result.errorMessage, contains('major_01'));
      expect(
        result.displayNameFor(
          const TarotCard(
            id: 'major_01',
            suit: 'major',
            number: 1,
            nameEn: 'The Magician',
            image: 'assets/cards/front/major_01.webp',
          ),
        ),
        'The Magician',
      );
    });

    test('normalizes unsupported language code to default id', () async {
      String? requestedPath;
      final repo = MeaningRepository(
        loadAssetString: (path) async {
          requestedPath = path;
          return '{"language": "id", "cards": {}}';
        },
      );

      final result = await repo.loadMeanings(language: 'fr');

      expect(requestedPath, AppConstants.meaningsIdAsset);
      expect(result.language, 'id');
    });
  });
}
