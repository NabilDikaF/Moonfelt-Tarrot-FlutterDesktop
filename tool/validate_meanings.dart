import 'dart:convert';
import 'dart:io';

/// Metadata minimal satu kartu dari `assets/data/cards.json` untuk validasi arti.
class CardMeta {
  const CardMeta({
    required this.id,
    required this.suit,
    required this.nameEn,
  });

  final String id;
  final String suit;
  final String nameEn;
}

/// Mem-parse dan memvalidasi metadata dasar 78 kartu dari string JSON `cards.json`.
List<CardMeta> parseCardsMeta(String cardsJsonRaw) {
  final decoded = jsonDecode(cardsJsonRaw);
  if (decoded is! List) {
    throw const FormatException('cards.json must be a JSON array.');
  }
  final result = <CardMeta>[];
  final seen = <String>{};
  for (final item in decoded) {
    if (item is! Map<String, dynamic>) {
      throw const FormatException('Each card entry in cards.json must be an object.');
    }
    final id = item['id'];
    final suit = item['suit'];
    final nameEn = item['name_en'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Card entry missing non-empty string "id".');
    }
    if (!seen.add(id)) {
      throw FormatException('Duplicate card id in cards.json: $id');
    }
    if (suit is! String || suit.isEmpty) {
      throw FormatException('Card $id missing non-empty string "suit".');
    }
    if (nameEn is! String || nameEn.isEmpty) {
      throw FormatException('Card $id missing non-empty string "name_en".');
    }
    result.add(CardMeta(id: id, suit: suit, nameEn: nameEn));
  }
  if (result.length != 78) {
    throw FormatException('cards.json must contain 78 cards, found ${result.length}.');
  }
  return result;
}

/// Memvalidasi isi berkas `meanings_<lang>.json` terhadap daftar kartu kanonik dan pagar keamanan.
List<String> validateMeaningsJson({
  required String rawJson,
  required String expectedLanguage,
  required List<CardMeta> expectedCards,
}) {
  final errors = <String>[];
  final Object? decoded;
  try {
    decoded = jsonDecode(rawJson);
  } on FormatException catch (error) {
    return ['[$expectedLanguage] Invalid JSON: ${error.message}'];
  }

  if (decoded is! Map<String, dynamic>) {
    return ['[$expectedLanguage] Root JSON must be an object.'];
  }
  if (decoded['language'] != expectedLanguage) {
    errors.add(
      '[$expectedLanguage] Field "language" must be "$expectedLanguage", found "${decoded['language']}".',
    );
  }

  final rawCards = decoded['cards'];
  if (rawCards is! Map<String, dynamic>) {
    errors.add('[$expectedLanguage] Field "cards" must be a JSON object.');
    return errors;
  }

  final cardById = {for (final card in expectedCards) card.id: card};
  final missingIds = cardById.keys.where((id) => !rawCards.containsKey(id)).toList();
  final extraIds = rawCards.keys.where((id) => !cardById.containsKey(id)).toList();
  if (missingIds.isNotEmpty) {
    errors.add('[$expectedLanguage] Missing card IDs: ${missingIds.join(', ')}');
  }
  if (extraIds.isNotEmpty) {
    errors.add('[$expectedLanguage] Unexpected card IDs: ${extraIds.join(', ')}');
  }

  final isId = expectedLanguage == 'id';
  final isEn = expectedLanguage == 'en';
  final idForbiddenPronouns = RegExp(r'\b(kamu|anda|kamumu)\b', caseSensitive: false);
  final enForbiddenPronouns = RegExp(
    r"\b(you|your|yours|yourself|yourselves|you're|you'll|you've|you'd|destined to|guaranteed to)\b",
    caseSensitive: false,
  );
  final idClinical = RegExp(
    r'\b(depresi|trauma|gangguan|kematian|bunuh|darah)\b',
    caseSensitive: false,
  );
  final enClinical = RegExp(
    r'\b(depression|depressed|trauma|traumatic|disorder|insomnia|suicide|suicidal|self-harm|kill|death|die|dying|blood|bleed|bleeding)\b',
    caseSensitive: false,
  );
  final idTheft = RegExp(
    r'\b(curi|mencuri|pencurian|tipu|menipu|penipuan)\b',
    caseSensitive: false,
  );
  final enTheft = RegExp(
    r'\b(steal|stealing|stolen|theft|thief|fraud|cheat|cheating|deceive|deception|liar|lying)\b',
    caseSensitive: false,
  );

  final trackedLimits = isId
      ? const {
          'sering': 4,
          'kadang': 4,
          'mencerminkan': 4,
          'menggambarkan': 4,
          'pembawaan': 2,
        }
      : const {
          'often': 4,
          'sometimes': 4,
          'reflects': 4,
          'depicts': 4,
          'demeanor': 2,
        };
  final minorStemPatterns = isId
      ? {
          'tenang': RegExp(r'\b\w*tenang\w*\b'),
          'jernih': RegExp(r'\b\w*jernih\w*\b'),
        }
      : {
          'calm': RegExp(r'\bcalm\w*\b'),
          'clear': RegExp(r'\b(clear|clearly|clarity)\b'),
        };

  final countsBySuit = <String, Map<String, int>>{};
  final minorStemCountsBySuit = <String, Map<String, int>>{};

  for (final card in expectedCards) {
    final entry = rawCards[card.id];
    if (entry == null) continue;
    if (entry is! Map<String, dynamic>) {
      errors.add('[$expectedLanguage:${card.id}] Entry must be a JSON object.');
      continue;
    }

    if (entry['name'] != card.nameEn) {
      errors.add(
        '[$expectedLanguage:${card.id}] Name mismatch: expected "${card.nameEn}", found "${entry['name']}".',
      );
    }

    final rawKeywords = entry['keywords'];
    if (rawKeywords is! List || rawKeywords.length < 2 || rawKeywords.length > 4) {
      errors.add('[$expectedLanguage:${card.id}] "keywords" must contain 2..4 items.');
    } else {
      for (final kw in rawKeywords) {
        if (kw is! String || kw.trim().isEmpty) {
          errors.add('[$expectedLanguage:${card.id}] Keyword must be a non-empty string.');
          break;
        }
        if (isId && idForbiddenPronouns.hasMatch(kw)) {
          errors.add('[$expectedLanguage:${card.id}] Forbidden pronoun in keyword "$kw".');
        }
        if (isEn && enForbiddenPronouns.hasMatch(kw)) {
          errors.add('[$expectedLanguage:${card.id}] Forbidden pronoun in keyword "$kw".');
        }
      }
      if (card.id == 'major_16') {
        final expectedKw = isId ? 'pengungkapan' : 'revelation';
        if (!rawKeywords.contains(expectedKw)) {
          errors.add('[$expectedLanguage:major_16] Keywords must include "$expectedKw".');
        }
      }
    }

    if (entry['reversed'] != null) {
      errors.add('[$expectedLanguage:${card.id}] "reversed" must be null in v0.2.');
    }

    final upright = entry['upright'];
    if (upright is! String || upright.trim().isEmpty) {
      errors.add('[$expectedLanguage:${card.id}] "upright" must be a non-empty string.');
      continue;
    }

    final sentences = upright
        .split('.')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (sentences.isEmpty || sentences.length > 3) {
      errors.add(
        '[$expectedLanguage:${card.id}] "upright" must have 1..3 sentences (found ${sentences.length}).',
      );
    }

    final words = upright
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length < 25 || words.length > 45) {
      errors.add(
        '[$expectedLanguage:${card.id}] "upright" word count ${words.length} outside 25..45.',
      );
    }

    final lower = upright.toLowerCase();
    if (isId) {
      if (upright.startsWith('Kartu ini')) {
        errors.add('[id:${card.id}] Must not open with "Kartu ini".');
      }
      if (idForbiddenPronouns.hasMatch(upright)) {
        errors.add('[id:${card.id}] Forbidden second-person pronoun found.');
      }
      if (card.id == 'cups_05' && !lower.contains('berdiri')) {
        errors.add('[id:cups_05] Must mention remaining cups "berdiri".');
      }
      if (const {'swords_03', 'swords_08', 'swords_09', 'swords_10'}.contains(card.id) &&
          idClinical.hasMatch(upright)) {
        errors.add('[id:${card.id}] Clinical or graphic term detected.');
      }
      if (card.id == 'swords_07' && idTheft.hasMatch(upright)) {
        errors.add('[id:swords_07] Theft/fraud accusation detected.');
      }
    } else if (isEn) {
      if (lower.startsWith('this card')) {
        errors.add('[en:${card.id}] Must not open with "This card".');
      }
      if (enForbiddenPronouns.hasMatch(upright)) {
        errors.add('[en:${card.id}] Forbidden second-person/deterministic phrasing found.');
      }
      if (card.id == 'cups_05' && !lower.contains('standing')) {
        errors.add('[en:cups_05] Must mention remaining cups "standing".');
      }
      if (const {'swords_03', 'swords_08', 'swords_09', 'swords_10'}.contains(card.id) &&
          enClinical.hasMatch(upright)) {
        errors.add('[en:${card.id}] Clinical or graphic term detected.');
      }
      if (card.id == 'swords_07' && enTheft.hasMatch(upright)) {
        errors.add('[en:swords_07] Theft/fraud accusation detected.');
      }
    }

    final suitCounts = countsBySuit.putIfAbsent(
      card.suit,
      () => {for (final word in trackedLimits.keys) word: 0},
    );
    for (final tracked in trackedLimits.keys) {
      final matches = RegExp('\\b$tracked\\b').allMatches(lower).length;
      suitCounts[tracked] = suitCounts[tracked]! + matches;
    }

    if (card.suit != 'major') {
      final stemCounts = minorStemCountsBySuit.putIfAbsent(
        card.suit,
        () => {for (final stem in minorStemPatterns.keys) stem: 0},
      );
      for (final stemEntry in minorStemPatterns.entries) {
        stemCounts[stemEntry.key] =
            stemCounts[stemEntry.key]! + stemEntry.value.allMatches(lower).length;
      }
    }
  }

  for (final suitEntry in countsBySuit.entries) {
    for (final wordEntry in suitEntry.value.entries) {
      final maxAllowed = trackedLimits[wordEntry.key]!;
      if (wordEntry.value > maxAllowed) {
        errors.add(
          '[$expectedLanguage:${suitEntry.key}] Word "${wordEntry.key}" repeated ${wordEntry.value} times (max $maxAllowed).',
        );
      }
    }
  }

  for (final suitEntry in minorStemCountsBySuit.entries) {
    for (final stemEntry in suitEntry.value.entries) {
      if (stemEntry.value > 4) {
        errors.add(
          '[$expectedLanguage:${suitEntry.key}] Stem "${stemEntry.key}" repeated ${stemEntry.value} times (max 4).',
        );
      }
    }
  }

  return errors;
}

/// Memvalidasi berkas `cards.json` dan semua berkas arti bahasa dari disk.
List<String> validateMeaningsFiles({
  String cardsPath = 'assets/data/cards.json',
  Map<String, String> meaningPaths = const {
    'id': 'assets/data/meanings_id.json',
    'en': 'assets/data/meanings_en.json',
  },
}) {
  final cardsFile = File(cardsPath);
  if (!cardsFile.existsSync()) {
    return ['Missing canonical deck file: $cardsPath'];
  }
  final List<CardMeta> cardsMeta;
  try {
    cardsMeta = parseCardsMeta(cardsFile.readAsStringSync());
  } catch (error) {
    return ['Failed to parse $cardsPath: $error'];
  }

  final errors = <String>[];
  for (final entry in meaningPaths.entries) {
    final lang = entry.key;
    final path = entry.value;
    final file = File(path);
    if (!file.existsSync()) {
      errors.add('[$lang] Missing meanings file: $path');
      continue;
    }
    errors.addAll(
      validateMeaningsJson(
        rawJson: file.readAsStringSync(),
        expectedLanguage: lang,
        expectedCards: cardsMeta,
      ),
    );
  }
  return errors;
}

void main(List<String> args) {
  final errors = validateMeaningsFiles();
  if (errors.isEmpty) {
    stdout.writeln('OK: 78 cards validated for id and en.');
    exitCode = 0;
    return;
  }

  stderr.writeln('FAIL: ${errors.length} validation error(s):');
  for (final error in errors) {
    stderr.writeln(' - $error');
  }
  exitCode = 1;
}
