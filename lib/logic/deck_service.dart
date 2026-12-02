import 'dart:math';

import '../models/drawn_card.dart';
import '../models/tarot_card.dart';

/// Layanan pengacakan deck menggunakan Fisher-Yates + `Random.secure()`.
/// Bebas dari import Flutter agar logika acak murni dan mudah diuji.
class DeckService {
  DeckService({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  /// Mengocok seluruh kartu dari awal dengan Fisher-Yates.
  /// Hasil acakan ditetapkan ke posisi grid 0..N-1 sebelum animasi dimulai.
  List<DrawnCard> shuffle(
    List<TarotCard> deck, {
    bool allowReversed = false,
  }) {
    final copy = List<TarotCard>.of(deck);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final temp = copy[i];
      copy[i] = copy[j];
      copy[j] = temp;
    }

    return List<DrawnCard>.generate(
      copy.length,
      (index) => DrawnCard(
        card: copy[index],
        // Orientasi terbalik (jika aktif di v0.3) ditentukan bersamaan saat kocok.
        reversed: allowReversed ? _random.nextBool() : false,
        tablePosition: index,
      ),
      growable: false,
    );
  }

  /// Memilih acak hanya sisa slot yang belum terisi dari kartu yang belum diambil.
  List<DrawnCard> pickRandomRemaining({
    required List<DrawnCard> deck,
    required Set<int> pickedPositions,
    required int targetCount,
  }) {
    final remainingSlots = targetCount - pickedPositions.length;
    if (remainingSlots <= 0) {
      return const [];
    }

    final available = deck
        .where((entry) => !pickedPositions.contains(entry.tablePosition))
        .toList();
    if (available.isEmpty) {
      return const [];
    }

    final takeCount =
        remainingSlots < available.length ? remainingSlots : available.length;

    // Fisher-Yates parsial dari belakang untuk mengambil `takeCount` kartu acak.
    final result = <DrawnCard>[];
    for (var k = 0; k < takeCount; k++) {
      final upper = available.length - k;
      final pickedIndex = _random.nextInt(upper);
      result.add(available[pickedIndex]);
      available[pickedIndex] = available[upper - 1];
    }
    return List<DrawnCard>.unmodifiable(result);
  }

  /// Menghasilkan sudut miring acak kecil (±maxDeg) untuk visual di meja,
  /// independen dari identitas kartu agar punggung kartu tidak membocorkan apa pun.
  List<double> generateTableTilts(int count, {double maxDeg = 1.5}) {
    return List<double>.generate(
      count,
      (_) => (_random.nextDouble() * 2.0 - 1.0) * maxDeg,
      growable: false,
    );
  }
}
