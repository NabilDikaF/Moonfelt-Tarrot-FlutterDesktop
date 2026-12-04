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

const _idStopwords = <String>{
  'yang', 'dan', 'di', 'ke', 'dari', 'dengan', 'untuk', 'pada', 'atau', 'ini',
  'itu', 'tidak', 'bisa', 'ada', 'dalam', 'agar', 'saat', 'lebih', 'juga',
  'tetap', 'namun', 'tetapi', 'melainkan', 'tanpa', 'menjadi', 'sebelum',
  'sebagai', 'oleh', 'sudah', 'belum', 'masih', 'secara', 'adalah', 'karena',
  'jika', 'bila', 'akan', 'dapat', 'saja', 'mana', 'hingga', 'ketika', 'ikut',
  'sama', 'serta', 'hal', 'diri',
};

const _idNonVerbMeWords = <String>{
  'meski', 'meskipun', 'memang', 'melainkan', 'menuju', 'menurut',
  'meja', 'menara', 'mereka',
};

bool _isIdMeVerbOpener(String word) =>
    word.startsWith('me') && word.length >= 5 && !_idNonVerbMeWords.contains(word);

RegExp _idTrackedWordPattern(String key) {
  switch (key) {
    case 'kadang':
      // Daftar bentuk eksplisit; `kadang-kadang` lebih dulu agar dihitung 1 kali, bukan 2.
      return RegExp(r'\b(kadang-kadang|terkadang|kadang)\b');
    case 'kerap':
      return RegExp(r'\b(kerapkali|kerap)\b');
    default:
      return RegExp('\\b$key\\b');
  }
}

const _enStopwords = <String>{
  'the', 'a', 'an', 'and', 'or', 'but', 'yet', 'to', 'of', 'in', 'on', 'at',
  'by', 'for', 'with', 'from', 'into', 'than', 'as', 'is', 'are', 'be', 'can',
  'may', 'that', 'this', 'it', 'its', 'while', 'when', 'where', 'before',
  'after', 'without', 'through', 'even', 'more', 'still', 'rather', 'instead',
  'own', 'not', 'no', 'so', 'too',
};

List<String> _wordTokens(String text) => RegExp(r'[a-z]+')
    .allMatches(text.toLowerCase())
    .map((m) => m.group(0)!)
    .toList();

void _checkSafetyAndTone({
  required List<String> errors,
  required String text,
  required String field,
  required String cardId,
  required bool isId,
  required bool isEn,
  required RegExp idForbiddenPronouns,
  required RegExp enForbiddenPronouns,
  required RegExp idClinical,
  required RegExp enClinical,
  required RegExp idTheft,
  required RegExp enTheft,
  required RegExp idDisability,
  required RegExp enDisability,
}) {
  final lower = text.toLowerCase();
  if (isId) {
    if (text.startsWith('Kartu ini')) {
      errors.add('[id:$cardId] Must not open with "Kartu ini" in "$field".');
    }
    if (idForbiddenPronouns.hasMatch(text)) {
      errors.add('[id:$cardId] Forbidden second-person pronoun found in "$field".');
    }
    final disMatch = idDisability.firstMatch(text);
    if (disMatch != null) {
      errors.add(
        '[id:$cardId] Disability metaphor "${disMatch.group(0)}" not allowed in "$field".',
      );
    }
    if (const {'swords_03', 'swords_08', 'swords_09', 'swords_10'}.contains(cardId) &&
        idClinical.hasMatch(text)) {
      errors.add('[id:$cardId] Clinical or graphic term detected in "$field".');
    }
    if (cardId == 'swords_07' && idTheft.hasMatch(text)) {
      errors.add('[id:swords_07] Theft/fraud accusation detected in "$field".');
    }
  } else if (isEn) {
    if (lower.startsWith('this card')) {
      errors.add('[en:$cardId] Must not open with "This card" in "$field".');
    }
    if (enForbiddenPronouns.hasMatch(text)) {
      errors.add(
        '[en:$cardId] Forbidden second-person/deterministic phrasing found in "$field".',
      );
    }
    final disMatch = enDisability.firstMatch(text);
    if (disMatch != null) {
      errors.add(
        '[en:$cardId] Disability metaphor "${disMatch.group(0)}" not allowed in "$field".',
      );
    }
    if (const {'swords_03', 'swords_08', 'swords_09', 'swords_10'}.contains(cardId) &&
        enClinical.hasMatch(text)) {
      errors.add('[en:$cardId] Clinical or graphic term detected in "$field".');
    }
    if (cardId == 'swords_07' && enTheft.hasMatch(text)) {
      errors.add('[en:swords_07] Theft/fraud accusation detected in "$field".');
    }
  }
}

/// Memvalidasi isi berkas `meanings_<lang>.json` terhadap daftar kartu kanonik dan pagar keamanan.
List<String> validateMeaningsJson({
  required String rawJson,
  required String expectedLanguage,
  required List<CardMeta> expectedCards,
  bool requireReversed = false,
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
  final idDisability = RegExp(
    r'\b(pincang|lumpuh|buta|tuli|gila|cacat)\b',
    caseSensitive: false,
  );
  final enDisability = RegExp(
    r'\b(crippled|lame|blind to|deaf to|insane)\b',
    caseSensitive: false,
  );

  final trackedLimits = isId
      ? const {
          'sering': 4,
          'kadang': 4,
          'mencerminkan': 4,
          'menggambarkan': 4,
          'pembawaan': 2,
          'terasa': 6,
        }
      : const {
          'often': 4,
          'sometimes': 4,
          'reflects': 4,
          'depicts': 4,
          'demeanor': 2,
        };
  final idReversedDeterministic = RegExp(
    r'\b(sudah dekat|pasti|akan|tidak menghapus)\b',
    caseSensitive: false,
  );
  const idReversedWordLimits = {
    'kerap': 3,
    'kadang': 3,
    'mudah': 3,
    'sebenarnya': 3,
    'terasa': 4,
    'tampak': 4,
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
  final suitTotalCards = <String, int>{};
  final revWordCountsBySuit = <String, Map<String, int>>{};
  final revSentenceOpenersBySuit = <String, Map<String, int>>{};
  final revSecondSentenceMeBySuit = <String, int>{};

  for (final card in expectedCards) {
    suitTotalCards[card.suit] = (suitTotalCards[card.suit] ?? 0) + 1;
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

    final rawReversed = entry['reversed'];
    if (rawReversed == null) {
      if (requireReversed) {
        errors.add(
          '[$expectedLanguage:${card.id}] "reversed" must be non-null for Gerbang Tahap 3.',
        );
      }
    } else if (rawReversed is! String) {
      errors.add(
        '[$expectedLanguage:${card.id}] "reversed" must be a string or null.',
      );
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
    _checkSafetyAndTone(
      errors: errors,
      text: upright,
      field: 'upright',
      cardId: card.id,
      isId: isId,
      isEn: isEn,
      idForbiddenPronouns: idForbiddenPronouns,
      enForbiddenPronouns: enForbiddenPronouns,
      idClinical: idClinical,
      enClinical: enClinical,
      idTheft: idTheft,
      enTheft: enTheft,
      idDisability: idDisability,
      enDisability: enDisability,
    );
    if (isId && card.id == 'cups_05' && !lower.contains('berdiri')) {
      errors.add('[id:cups_05] Must mention remaining cups "berdiri".');
    } else if (isEn && card.id == 'cups_05' && !lower.contains('standing')) {
      errors.add('[en:cups_05] Must mention remaining cups "standing".');
    }

    if (rawReversed is String) {
      final revTrimmed = rawReversed.trim();
      if (revTrimmed.isEmpty) {
        errors.add('[$expectedLanguage:${card.id}] "reversed" must not be blank.');
      } else {
        final revSentences = revTrimmed
            .split('.')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        if (revSentences.isEmpty || revSentences.length > 2) {
          errors.add(
            '[$expectedLanguage:${card.id}] "reversed" must have 1..2 sentences (found ${revSentences.length}).',
          );
        }
        final revWords = revTrimmed
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .toList();
        if (revWords.length < 20 || revWords.length > 40) {
          errors.add(
            '[$expectedLanguage:${card.id}] "reversed" word count ${revWords.length} outside 20..40.',
          );
        }
        _checkSafetyAndTone(
          errors: errors,
          text: revTrimmed,
          field: 'reversed',
          cardId: card.id,
          isId: isId,
          isEn: isEn,
          idForbiddenPronouns: idForbiddenPronouns,
          enForbiddenPronouns: enForbiddenPronouns,
          idClinical: idClinical,
          enClinical: enClinical,
          idTheft: idTheft,
          enTheft: enTheft,
          idDisability: idDisability,
          enDisability: enDisability,
        );
        if (isId) {
          final detMatch = idReversedDeterministic.firstMatch(revTrimmed);
          if (detMatch != null) {
            errors.add(
              '[id:${card.id}] Deterministic phrasing "${detMatch.group(0)}" not allowed in "reversed".',
            );
          }
          final revLower = revTrimmed.toLowerCase();
          final revCounts = revWordCountsBySuit.putIfAbsent(
            card.suit,
            () => {for (final word in idReversedWordLimits.keys) word: 0},
          );
          for (final word in idReversedWordLimits.keys) {
            revCounts[word] =
                revCounts[word]! + _idTrackedWordPattern(word).allMatches(revLower).length;
          }
          final openerCounts = revSentenceOpenersBySuit.putIfAbsent(
            card.suit,
            () => <String, int>{},
          );
          for (final s in revSentences) {
            final firstWord = RegExp(r'[a-z]+').firstMatch(s.toLowerCase())?.group(0);
            if (firstWord != null) {
              openerCounts[firstWord] = (openerCounts[firstWord] ?? 0) + 1;
            }
          }
          if (revSentences.length >= 2) {
            final secondOpener = RegExp(r'[a-z]+')
                .firstMatch(revSentences[1].toLowerCase())
                ?.group(0);
            if (secondOpener != null && _isIdMeVerbOpener(secondOpener)) {
              revSecondSentenceMeBySuit[card.suit] =
                  (revSecondSentenceMeBySuit[card.suit] ?? 0) + 1;
            }
          }
        }

        // Pagar kemiripan terhadap teks upright pada kartu yang sama.
        final upTokens = _wordTokens(upright);
        final revTokens = _wordTokens(revTrimmed);
        if (upTokens.length >= 4 && revTokens.length >= 4) {
          final upFourGrams = <String>{
            for (var i = 0; i <= upTokens.length - 4; i++)
              upTokens.sublist(i, i + 4).join(' '),
          };
          for (var i = 0; i <= revTokens.length - 4; i++) {
            final gram = revTokens.sublist(i, i + 4).join(' ');
            if (upFourGrams.contains(gram)) {
              errors.add(
                '[$expectedLanguage:${card.id}] "reversed" repeats upright 4-gram "$gram".',
              );
              break;
            }
          }
        }
        final stopwords = isId ? _idStopwords : _enStopwords;
        final upSet = upTokens.where((w) => !stopwords.contains(w)).toSet();
        final revSet = revTokens.where((w) => !stopwords.contains(w)).toSet();
        final union = {...upSet, ...revSet};
        if (union.isNotEmpty) {
          final overlap = upSet.intersection(revSet).toList()..sort();
          final jaccard = overlap.length / union.length;
          if (jaccard > 0.40) {
            final pct = (jaccard * 100).toStringAsFixed(1);
            errors.add(
              '[$expectedLanguage:${card.id}] "reversed" Jaccard similarity $pct% > 40% (overlap: ${overlap.join(', ')}).',
            );
          }
        }
      }
    }

    final suitCounts = countsBySuit.putIfAbsent(
      card.suit,
      () => {for (final word in trackedLimits.keys) word: 0},
    );
    for (final tracked in trackedLimits.keys) {
      final pattern = isId ? _idTrackedWordPattern(tracked) : RegExp('\\b$tracked\\b');
      final matches = pattern.allMatches(lower).length;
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

  for (final suitEntry in revWordCountsBySuit.entries) {
    for (final wordEntry in suitEntry.value.entries) {
      final maxAllowed = idReversedWordLimits[wordEntry.key]!;
      if (wordEntry.value > maxAllowed) {
        errors.add(
          '[id:${suitEntry.key}] Reversed word "${wordEntry.key}" repeated ${wordEntry.value} times (max $maxAllowed).',
        );
      }
    }
  }

  for (final suitEntry in revSentenceOpenersBySuit.entries) {
    for (final openerEntry in suitEntry.value.entries) {
      if (openerEntry.value > 3) {
        errors.add(
          '[id:${suitEntry.key}] Reversed sentence opener "${openerEntry.key}" repeated ${openerEntry.value} times (max 3).',
        );
      }
    }
  }

  for (final suitEntry in revSecondSentenceMeBySuit.entries) {
    final total = suitTotalCards[suitEntry.key] ?? 0;
    final maxMe = (total * 0.20).floor();
    if (suitEntry.value > maxMe) {
      errors.add(
        '[id:${suitEntry.key}] Reversed second-sentence "me-" verb opener count ${suitEntry.value} exceeds 20% of $total cards (max $maxMe).',
      );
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
  bool requireReversed = false,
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
        requireReversed: requireReversed,
      ),
    );
  }
  return errors;
}

void main(List<String> args) {
  final requireReversed = args.contains('--require-reversed');
  final errors = validateMeaningsFiles(requireReversed: requireReversed);
  if (errors.isEmpty) {
    final suffix = requireReversed ? ' (reversed required)' : '';
    stdout.writeln('OK: 78 cards validated for id and en$suffix.');
    exitCode = 0;
    return;
  }

  stderr.writeln('FAIL: ${errors.length} validation error(s):');
  for (final error in errors) {
    stderr.writeln(' - $error');
  }
  exitCode = 1;
}
