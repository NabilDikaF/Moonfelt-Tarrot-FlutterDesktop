import '../config/app_constants.dart';

/// Data murni satu kartu tarot sesuai kontrak `cards.json`.
class TarotCard {
  const TarotCard({
    required this.id,
    required this.suit,
    required this.number,
    required this.nameEn,
    required this.image,
  });

  final String id;
  final String suit;
  final int number;
  final String nameEn;
  final String image;

  factory TarotCard.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final suit = json['suit'];
    final number = json['number'];
    final nameEn = json['name_en'];
    final image = json['image'];

    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Field "id" harus string non-kosong.');
    }
    if (suit is! String || !AppConstants.validSuits.contains(suit)) {
      throw FormatException('Field "suit" tidak valid: $suit');
    }
    if (number is! int) {
      throw FormatException('Field "number" harus integer: $number');
    }
    if (suit == 'major' && (number < 0 || number > 21)) {
      throw FormatException('Nomor Major Arcana harus 0..21: $number');
    }
    if (suit != 'major' && (number < 1 || number > 14)) {
      throw FormatException('Nomor Minor Arcana harus 1..14: $number');
    }
    if (nameEn is! String || nameEn.trim().isEmpty) {
      throw const FormatException('Field "name_en" harus string non-kosong.');
    }
    if (image is! String || image.trim().isEmpty) {
      throw const FormatException('Field "image" harus string non-kosong.');
    }

    return TarotCard(
      id: id,
      suit: suit,
      number: number,
      nameEn: nameEn,
      image: image,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TarotCard && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
