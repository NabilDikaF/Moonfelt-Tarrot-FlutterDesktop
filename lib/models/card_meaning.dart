/// Data arti satu kartu tarot sesuai skema `meanings_<lang>.json` (tanpa import Flutter).
class CardMeaning {
  CardMeaning({
    required this.cardId,
    required this.name,
    required List<String> keywords,
    required this.upright,
    this.reversed,
  }) : keywords = List<String>.unmodifiable(keywords);

  final String cardId;
  final String name;
  final List<String> keywords;
  final String upright;
  final String? reversed;

  bool get hasReversedText =>
      reversed != null && reversed!.trim().isNotEmpty;

  /// Mengembalikan teks arti sesuai orientasi kartu dengan fallback ke `upright`.
  String textForOrientation({bool isReversed = false}) {
    if (isReversed && hasReversedText) {
      return reversed!;
    }
    return upright;
  }

  factory CardMeaning.fromJson(String cardId, Map<String, dynamic> json) {
    final name = json['name'];
    final rawKeywords = json['keywords'];
    final upright = json['upright'];
    final reversed = json['reversed'];

    if (name is! String || name.trim().isEmpty) {
      throw FormatException('Arti "$cardId" kehilangan field "name".');
    }
    if (rawKeywords is! List || rawKeywords.isEmpty) {
      throw FormatException('Arti "$cardId" kehilangan daftar "keywords".');
    }
    final keywords = <String>[];
    for (final item in rawKeywords) {
      if (item is! String || item.trim().isEmpty) {
        throw FormatException('Keyword "$cardId" harus berupa string non-kosong.');
      }
      keywords.add(item.trim());
    }
    if (upright is! String || upright.trim().isEmpty) {
      throw FormatException('Arti "$cardId" kehilangan teks "upright".');
    }
    if (reversed != null && reversed is! String) {
      throw FormatException('Field "reversed" pada "$cardId" harus string atau null.');
    }

    return CardMeaning(
      cardId: cardId,
      name: name.trim(),
      keywords: keywords,
      upright: upright.trim(),
      reversed: (reversed as String?)?.trim(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardMeaning &&
          runtimeType == other.runtimeType &&
          cardId == other.cardId &&
          name == other.name &&
          upright == other.upright &&
          reversed == other.reversed &&
          _listEquals(keywords, other.keywords);

  @override
  int get hashCode => Object.hash(
        cardId,
        name,
        upright,
        reversed,
        Object.hashAll(keywords),
      );

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
