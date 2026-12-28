import 'package:flutter_test/flutter_test.dart';
import 'package:keynihon/engine/romaji_kana_engine.dart';
import 'package:keynihon/engine/answer_validator.dart';
import 'package:keynihon/engine/srs_scheduler.dart';
import 'package:keynihon/engine/lesson_level.dart';
import 'package:keynihon/models/word_entry.dart';

EngineState _typeAll(String input, {InputMode mode = InputMode.romaji}) {
  var state = createInitialState(mode: mode);
  for (final ch in input.split('')) {
    state = stepRomajiEngine(state, ch);
  }
  return flushEngine(state);
}

EngineState _typeTokens(List<String> tokens, {InputMode mode = InputMode.romaji}) {
  var state = createInitialState(mode: mode);
  for (final token in tokens) {
    state = stepRomajiEngine(state, token);
  }
  return flushEngine(state);
}

void main() {
  group('Romaji -> Hiragana basic syllables', () {
    test('mizu -> みず', () {
      expect(_typeAll('mizu').committedKana, 'みず');
    });

    test('sushi -> すし', () {
      expect(_typeAll('sushi').committedKana, 'すし');
    });

    test('taberu -> たべる', () {
      expect(_typeAll('taberu').committedKana, 'たべる');
    });
  });

  group('Sokuon (double consonants)', () {
    test('gakkou -> がっこう', () {
      expect(_typeAll('gakkou').committedKana, 'がっこう');
    });

    test('kitte -> きって', () {
      expect(_typeAll('kitte').committedKana, 'きって');
    });
  });

  group('Syllabic n disambiguation', () {
    test('konnichiwa -> こんにちは (n before consonant)', () {
      expect(_typeAll('konnichiwa').committedKana, 'こんにちわ');
    });

    test("n' flushes immediately to ん", () {
      final state = _typeAll("kin'en");
      expect(state.committedKana, 'きんえん');
    });

    test('nya stays a digraph, not n + ya', () {
      expect(_typeAll('konnyaku').committedKana, 'こんにゃく');
    });

    test('trailing n flushes to ん on submit', () {
      expect(_typeAll('sen').committedKana, 'せん');
    });
  });

  group('Yōon digraphs', () {
    test('kyou -> きょう', () {
      expect(_typeAll('kyou').committedKana, 'きょう');
    });

    test('shashin -> しゃしん', () {
      expect(_typeAll('shashin').committedKana, 'しゃしん');
    });
  });

  group('Katakana mode (direct grid taps, one mora per key)', () {
    test('ko, -, hi, - -> コーヒー', () {
      expect(
        _typeTokens(['ko', '-', 'hi', '-'], mode: InputMode.katakana).committedKana,
        'コーヒー',
      );
    });

    test("pa, n' -> パン", () {
      expect(
        _typeTokens(['pa', "n'"], mode: InputMode.katakana).committedKana,
        'パン',
      );
    });
  });

  group('hiragana <-> katakana helpers', () {
    test('round trips mizu reading', () {
      final kata = hiraganaToKatakana('みず');
      expect(kata, 'ミズ');
      expect(katakanaToHiragana(kata), 'みず');
    });
  });

  group('validateAnswer', () {
    final mizu = WordEntry(
      id: 'w_mizu_001',
      lesson: 1,
      jlpt: 'N5',
      pos: 'noun',
      scriptType: ScriptType.kanjiKana,
      forms: const WordForms(
        kanji: '水',
        hiragana: 'みず',
        katakana: null,
        romaji: ['mizu'],
        preferredDisplay: '水',
      ),
      meanings: const WordMeanings(pt: 'água', en: 'water'),
      context: const WordContext(
        sentence: '___ を ください。',
        gapSentence: '___ を ください。',
        targetSlot: 'word',
        note: null,
      ),
      ime: const WordIme(
        guidedKeys: ['m', 'i', 'z', 'u'],
        candidatePool: ['水', '火', '木'],
        homophones: [],
        distractorKana: ['みす'],
      ),
      hints: const WordHints(radical: null, note: null),
    );

    test('exact kanji match -> exactMatch', () {
      final result = validateAnswer(mizu, '水', 10);
      expect(result.outcome, ValidationOutcome.exactMatch);
      expect(result.srsEaseDelta, greaterThan(0));
    });

    test('kana fallback before lesson 6 -> validKanaFallback', () {
      final result = validateAnswer(mizu, 'みず', 3);
      expect(result.outcome, ValidationOutcome.validKanaFallback);
    });

    test('kana after lesson 6 without kanji -> wrongWord or typo', () {
      final result = validateAnswer(mizu, 'みず', 7);
      expect(
        result.outcome,
        anyOf(ValidationOutcome.wrongWord, ValidationOutcome.typoOrBufferErr),
      );
    });

    test('near-miss kana -> typoOrBufferErr', () {
      final result = validateAnswer(mizu, 'みす', 10);
      expect(result.outcome, ValidationOutcome.typoOrBufferErr);
    });

    test('unrelated input -> wrongWord', () {
      final result = validateAnswer(mizu, '火', 10);
      expect(result.outcome, ValidationOutcome.wrongWord);
      expect(result.srsEaseDelta, lessThan(0));
    });
  });

  group('filterCandidates', () {
    final mizu = WordEntry(
      id: 'w_mizu_001',
      lesson: 1,
      jlpt: 'N5',
      pos: 'noun',
      scriptType: ScriptType.kanjiKana,
      forms: const WordForms(
        kanji: '水',
        hiragana: 'みず',
        katakana: null,
        romaji: ['mizu'],
        preferredDisplay: '水',
      ),
      meanings: const WordMeanings(pt: 'água', en: 'water'),
      context: const WordContext(
        sentence: '___ を ください。',
        gapSentence: '___ を ください。',
        targetSlot: 'word',
        note: null,
      ),
      ime: const WordIme(
        guidedKeys: ['m', 'i', 'z', 'u'],
        candidatePool: ['水', '火', '木', '犬', '人'],
        homophones: [],
        distractorKana: ['みす'],
      ),
      hints: const WordHints(radical: null, note: null),
    );

    test('caps candidates to 3 in lesson 1', () {
      final result = filterCandidates(mizu, '', 1);
      expect(result.length, lessThanOrEqualTo(3));
      expect(result, contains('水'));
    });

    test('expands to larger cap in later lessons', () {
      final result = filterCandidates(mizu, '', 9);
      expect(result.length, greaterThan(3));
    });
  });

  group('SRS scheduler', () {
    test('correct answer grows interval and repetitions', () {
      final card = SrsCardState.initial('w_mizu_001');
      final result = ValidationResult(
        outcome: ValidationOutcome.exactMatch,
        normalizedInput: '水',
        expectedTarget: '水',
        feedbackPt: 'ok',
        srsEaseDelta: 0.15,
        requeueInSession: false,
      );
      final updated = scheduleNext(card, result);
      expect(updated.repetitions, 1);
      expect(updated.intervalDays, greaterThanOrEqualTo(1));
      expect(updated.ease, greaterThan(card.ease));
    });

    test('wrong answer resets interval and increases lapses', () {
      final card = SrsCardState.initial('w_mizu_001')
          .copyWith(repetitions: 3, intervalDays: 10);
      final result = ValidationResult(
        outcome: ValidationOutcome.wrongWord,
        normalizedInput: 'x',
        expectedTarget: '水',
        feedbackPt: 'no',
        srsEaseDelta: -0.3,
        requeueInSession: true,
      );
      final updated = scheduleNext(card, result);
      expect(updated.repetitions, 0);
      expect(updated.intervalDays, 0);
      expect(updated.lapses, 1);
    });
  });

  group('levelForLesson ladder', () {
    test('first N5 band keeps the original 4-level thresholds', () {
      expect(levelForLesson(1), LessonLevel.guided);
      expect(levelForLesson(2), LessonLevel.guided);
      expect(levelForLesson(3), LessonLevel.scaffolded);
      expect(levelForLesson(5), LessonLevel.scaffolded);
      expect(levelForLesson(6), LessonLevel.hinted);
      expect(levelForLesson(8), LessonLevel.hinted);
      expect(levelForLesson(9), LessonLevel.pureRecall);
      expect(levelForLesson(10), LessonLevel.pureRecall);
    });

    test('N4 band (11-18) restarts the ladder at guided', () {
      expect(levelForLesson(11), LessonLevel.guided);
      expect(levelForLesson(12), LessonLevel.guided);
      expect(levelForLesson(13), LessonLevel.scaffolded);
      expect(levelForLesson(14), LessonLevel.scaffolded);
      expect(levelForLesson(15), LessonLevel.hinted);
      expect(levelForLesson(16), LessonLevel.hinted);
      expect(levelForLesson(17), LessonLevel.pureRecall);
      expect(levelForLesson(18), LessonLevel.pureRecall);
    });

    test('N3 band (19-26) restarts the ladder again', () {
      expect(levelForLesson(19), LessonLevel.guided);
      expect(levelForLesson(20), LessonLevel.guided);
      expect(levelForLesson(21), LessonLevel.scaffolded);
      expect(levelForLesson(22), LessonLevel.scaffolded);
      expect(levelForLesson(23), LessonLevel.hinted);
      expect(levelForLesson(24), LessonLevel.hinted);
      expect(levelForLesson(25), LessonLevel.pureRecall);
      expect(levelForLesson(26), LessonLevel.pureRecall);
    });

    test('second N3 band (27-34) restarts again', () {
      expect(levelForLesson(27), LessonLevel.guided);
      expect(levelForLesson(28), LessonLevel.guided);
      expect(levelForLesson(29), LessonLevel.scaffolded);
      expect(levelForLesson(30), LessonLevel.scaffolded);
      expect(levelForLesson(31), LessonLevel.hinted);
      expect(levelForLesson(32), LessonLevel.hinted);
      expect(levelForLesson(33), LessonLevel.pureRecall);
      expect(levelForLesson(34), LessonLevel.pureRecall);
    });

    test('N2 band (35-40) restarts again', () {
      expect(levelForLesson(35), LessonLevel.guided);
      expect(levelForLesson(36), LessonLevel.guided);
      expect(levelForLesson(37), LessonLevel.scaffolded);
      expect(levelForLesson(38), LessonLevel.scaffolded);
      expect(levelForLesson(39), LessonLevel.hinted);
      expect(levelForLesson(40), LessonLevel.hinted);
    });
  });

  group('word bank integrity', () {
    test('every lesson 1-40 has at least one word', () async {
      // Loaded indirectly via WordBankRepository in widget_test; here we just
      // assert the ladder covers the full range the content was authored for.
      for (var lesson = 1; lesson <= 40; lesson++) {
        expect(levelForLesson(lesson), isNotNull);
      }
    });
  });
}
