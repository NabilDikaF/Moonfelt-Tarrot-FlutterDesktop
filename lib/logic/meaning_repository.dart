import 'dart:convert';

import '../config/app_constants.dart';
import '../models/app_settings.dart';
import '../models/card_meaning.dart';
import '../models/tarot_card.dart';
import 'card_repository.dart';

/// Hasil pemuatan berkas arti kartu per bahasa lengkap dengan helper fallback aman.
class MeaningLoadResult {
  MeaningLoadResult({
    required this.language,
    required Map<String, CardMeaning> meanings,
    this.errorMessage,
    this.isFallback = false,
  }) : meanings = Map<String, CardMeaning>.unmodifiable(meanings);

  final String language;
  final Map<String, CardMeaning> meanings;
  final String? errorMessage;
  final bool isFallback;

  CardMeaning? meaningFor(String cardId) => meanings[cardId];

  String displayNameFor(TarotCard card) => meanings[card.id]?.name ?? card.nameEn;
}

/// Memuat dan memvalidasi arti kartu dari `meanings_<lang>.json` dengan fallback aman
/// jika berkas hilang, JSON rusak, atau suatu id kartu tidak ditemukan.
class MeaningRepository {
  MeaningRepository({required this.loadAssetString});

  final AssetStringLoader loadAssetString;

  Future<MeaningLoadResult> loadMeanings({
    String language = AppConstants.defaultLanguage,
  }) async {
    final normalizedLanguage = AppSettings.normalizeLanguage(language);
    final assetPath = AppConstants.meaningsAssetForLanguage(normalizedLanguage);
    try {
      final rawJson = await loadAssetString(assetPath);
      return parseMeanings(rawJson, expectedLanguage: normalizedLanguage);
    } catch (error) {
      return MeaningLoadResult(
        language: normalizedLanguage,
        meanings: const {},
        errorMessage: 'Gagal memuat arti kartu ($assetPath): $error',
        isFallback: true,
      );
    }
  }

  static MeaningLoadResult parseMeanings(
    String rawJson, {
    required String expectedLanguage,
  }) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Berkas meanings harus berupa objek JSON.');
    }

    final rawCards = decoded['cards'];
    if (rawCards is! Map<String, dynamic>) {
      throw const FormatException('Field "cards" pada berkas meanings tidak valid.');
    }

    final meanings = <String, CardMeaning>{};
    final skippedWarnings = <String>[];
    final fileLanguage = decoded['language'];
    if (fileLanguage != expectedLanguage) {
      skippedWarnings.add(
        'Bahasa berkas "$fileLanguage" tidak sesuai target "$expectedLanguage".',
      );
    }

    for (final entry in rawCards.entries) {
      final value = entry.value;
      if (value is! Map<String, dynamic>) {
        skippedWarnings.add('Entri "${entry.key}" bukan objek JSON.');
        continue;
      }
      try {
        meanings[entry.key] = CardMeaning.fromJson(entry.key, value);
      } catch (error) {
        skippedWarnings.add('Entri "${entry.key}" dilewati: $error');
      }
    }

    return MeaningLoadResult(
      language: expectedLanguage,
      meanings: meanings,
      errorMessage: skippedWarnings.isEmpty ? null : skippedWarnings.join(' '),
      isFallback: meanings.isEmpty,
    );
  }
}
