import 'dart:convert';

import '../config/app_constants.dart';
import '../models/tarot_card.dart';

/// Fungsi pemuat berkas teks asinkron agar `logic/` tetap bebas import Flutter.
typedef AssetStringLoader = Future<String> Function(String path);

class CardLoadResult {
  const CardLoadResult({
    required this.cards,
    this.errorMessage,
    this.isFallback = false,
  });

  final List<TarotCard> cards;
  final String? errorMessage;
  final bool isFallback;
}

/// Memuat dan memvalidasi 78 kartu dari `cards.json` dengan fallback aman.
class CardRepository {
  CardRepository({required this.loadAssetString});

  final AssetStringLoader loadAssetString;

  Future<CardLoadResult> loadCards({
    String assetPath = AppConstants.cardsJsonAsset,
  }) async {
    try {
      final rawJson = await loadAssetString(assetPath);
      final cards = parseAndValidate(rawJson);
      return CardLoadResult(cards: cards);
    } catch (error) {
      return CardLoadResult(
        cards: buildFallbackDeck(),
        errorMessage: 'Gagal memuat data kartu ($assetPath): $error',
        isFallback: true,
      );
    }
  }

  static List<TarotCard> parseAndValidate(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) {
      throw const FormatException('cards.json harus berupa array JSON.');
    }
    if (decoded.length != AppConstants.totalCards) {
      throw FormatException(
        'Jumlah kartu harus ${AppConstants.totalCards}, ditemukan ${decoded.length}.',
      );
    }

    final cards = <TarotCard>[];
    final seenIds = <String>{};

    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Setiap entri kartu harus berupa objek JSON.');
      }
      final card = TarotCard.fromJson(item);
      if (!seenIds.add(card.id)) {
        throw FormatException('Ditemukan id kartu duplikat: ${card.id}');
      }
      cards.add(card);
    }

    return List<TarotCard>.unmodifiable(cards);
  }

  /// Menghasilkan 78 kartu placeholder bernomor unik jika berkas data hilang/rusak
  /// sehingga aplikasi tetap dapat berjalan tanpa crash.
  static List<TarotCard> buildFallbackDeck() {
    final fallback = <TarotCard>[];
    for (var i = 0; i <= 21; i++) {
      final numStr = i.toString().padLeft(2, '0');
      final id = 'major_$numStr';
      fallback.add(
        TarotCard(
          id: id,
          suit: 'major',
          number: i,
          nameEn: 'Major Arcana $i',
          image: 'assets/cards/front/$id.webp',
        ),
      );
    }
    for (final suit in const ['wands', 'cups', 'swords', 'pentacles']) {
      final suitTitle = '${suit[0].toUpperCase()}${suit.substring(1)}';
      for (var n = 1; n <= 14; n++) {
        final numStr = n.toString().padLeft(2, '0');
        final id = '${suit}_$numStr';
        fallback.add(
          TarotCard(
            id: id,
            suit: suit,
            number: n,
            nameEn: '$suitTitle $n',
            image: 'assets/cards/front/$id.webp',
          ),
        );
      }
    }
    return List<TarotCard>.unmodifiable(fallback);
  }
}
