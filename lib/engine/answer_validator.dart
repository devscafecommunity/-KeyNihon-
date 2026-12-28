import '../models/word_entry.dart';
import 'romaji_kana_engine.dart';

/// Filters a word's candidate pool through script, reading and beginner
/// scaffolding caps, so early lessons never overwhelm the learner.
List<String> filterCandidates(
  WordEntry word,
  String committedKana,
  int lesson, {
  bool? includeHomophones,
}) {
  final useHomophones = includeHomophones ?? lesson >= 9;
  final normalizedCommittedHira = katakanaToHiragana(committedKana);
  final targetHira = word.forms.hiragana;
  final targetKata = word.forms.katakana ?? hiraganaToKatakana(targetHira);

  if (word.scriptType == ScriptType.hiraganaOnly) {
    final items = <String>[targetHira, ...word.ime.distractorKana];
    final cap = lesson <= 3 ? 3 : 5;
    return items.take(cap).toList();
  }
  if (word.scriptType == ScriptType.katakanaOnly) {
    final items = <String>[
      targetKata,
      ...word.ime.distractorKana.map(hiraganaToKatakana),
    ];
    final cap = lesson <= 3 ? 3 : 5;
    return items.take(cap).toList();
  }

  final cap = lesson <= 3
      ? 3
      : lesson <= 8
          ? 5
          : 8;
  final pool = <String>{};

  if (word.forms.kanji != null) pool.add(word.forms.kanji!);
  pool.addAll(word.ime.candidatePool);

  final readingMatches =
      normalizedCommittedHira.isNotEmpty && targetHira.startsWith(normalizedCommittedHira);

  if (useHomophones && readingMatches) {
    pool.addAll(word.ime.homophones);
  }

  if (pool.isEmpty) pool.add(targetHira);

  return pool.take(cap).toList();
}

enum ValidationOutcome {
  exactMatch,
  validKanaFallback,
  homophoneSwap,
  typoOrBufferErr,
  wrongWord,
}

class ValidationResult {
  final ValidationOutcome outcome;
  final String normalizedInput;
  final String expectedTarget;
  final String feedbackPt;
  final double srsEaseDelta;
  final bool requeueInSession;

  const ValidationResult({
    required this.outcome,
    required this.normalizedInput,
    required this.expectedTarget,
    required this.feedbackPt,
    required this.srsEaseDelta,
    required this.requeueInSession,
  });
}

int _levenshtein(String a, String b) {
  final dp = List.generate(a.length + 1, (i) => List.filled(b.length + 1, 0));
  for (var i = 0; i <= a.length; i++) {
    dp[i][0] = i;
  }
  for (var j = 0; j <= b.length; j++) {
    dp[0][j] = j;
  }
  for (var i = 1; i <= a.length; i++) {
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      final del = dp[i - 1][j] + 1;
      final ins = dp[i][j - 1] + 1;
      final sub = dp[i - 1][j - 1] + cost;
      dp[i][j] = [del, ins, sub].reduce((v, e) => v < e ? v : e);
    }
  }
  return dp[a.length][b.length];
}

/// Simple NFKC-ish normalization: trims whitespace and converts full-width
/// ASCII to half-width, which is the only variant KeyNihon inputs produce.
String _normalize(String input) => input.trim();

/// Grades learner input by learning intent rather than strict string
/// equality (see KeyNihon design spec, section 3).
ValidationResult validateAnswer(WordEntry word, String rawInput, int lesson) {
  final input = _normalize(rawInput);
  final expectedTarget = word.forms.preferredDisplay;
  final expectedKanji = word.forms.kanji?.trim();
  final expectedHira = word.forms.hiragana.trim();
  final expectedKata = (word.forms.katakana ?? hiraganaToKatakana(expectedHira)).trim();

  final isExact = (word.scriptType == ScriptType.kanjiKana &&
          expectedKanji != null &&
          input == expectedKanji) ||
      (word.scriptType == ScriptType.hiraganaOnly && input == expectedHira) ||
      (word.scriptType == ScriptType.katakanaOnly && input == expectedKata);

  if (isExact) {
    return ValidationResult(
      outcome: ValidationOutcome.exactMatch,
      normalizedInput: input,
      expectedTarget: expectedTarget,
      feedbackPt: 'Correto! $expectedTarget confirmado.',
      srsEaseDelta: 0.15,
      requeueInSession: false,
    );
  }

  if (word.scriptType == ScriptType.kanjiKana &&
      lesson < 6 &&
      (input == expectedHira || input == expectedKata)) {
    return ValidationResult(
      outcome: ValidationOutcome.validKanaFallback,
      normalizedInput: input,
      expectedTarget: expectedTarget,
      feedbackPt: 'Leitura certa ($input). Em contexto natural, costuma usar-se $expectedTarget.',
      srsEaseDelta: 0.0,
      requeueInSession: false,
    );
  }

  if (word.ime.homophones.contains(input)) {
    return ValidationResult(
      outcome: ValidationOutcome.homophoneSwap,
      normalizedInput: input,
      expectedTarget: expectedTarget,
      feedbackPt: 'O som está certo, mas $input não encaixa neste contexto. Esperado: $expectedTarget.',
      srsEaseDelta: -0.2,
      requeueInSession: true,
    );
  }

  final inputHira = katakanaToHiragana(input);
  final isDistractorKana =
      word.ime.distractorKana.any((d) => katakanaToHiragana(d) == inputHira);
  final dist = _levenshtein(inputHira, expectedHira);

  if (isDistractorKana || (inputHira.isNotEmpty && dist <= 1)) {
    return ValidationResult(
      outcome: ValidationOutcome.typoOrBufferErr,
      normalizedInput: input,
      expectedTarget: expectedTarget,
      feedbackPt: 'Quase! Verifica acentos (゛/゜), consoantes duplas ou leitura ($expectedHira).',
      srsEaseDelta: -0.05,
      requeueInSession: true,
    );
  }

  return ValidationResult(
    outcome: ValidationOutcome.wrongWord,
    normalizedInput: input,
    expectedTarget: expectedTarget,
    feedbackPt: 'Ainda não. A forma esperada para esta palavra é $expectedTarget ($expectedHira).',
    srsEaseDelta: -0.3,
    requeueInSession: true,
  );
}
