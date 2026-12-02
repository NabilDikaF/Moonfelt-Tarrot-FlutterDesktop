import 'tarot_card.dart';

/// Kartu hasil pengacakan beserta orientasi dan posisi tetapnya di grid meja.
class DrawnCard {
  const DrawnCard({
    required this.card,
    required this.reversed,
    required this.tablePosition,
  });

  final TarotCard card;

  // Ditetapkan pada saat pengacakan agar hasil tidak berubah di tengah jalan.
  final bool reversed;
  final int tablePosition;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DrawnCard &&
          runtimeType == other.runtimeType &&
          card == other.card &&
          reversed == other.reversed &&
          tablePosition == other.tablePosition;

  @override
  int get hashCode => Object.hash(card, reversed, tablePosition);
}
