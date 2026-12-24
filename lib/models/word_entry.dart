/// Script family a word should be trained with.
enum ScriptType { hiraganaOnly, katakanaOnly, kanjiKana }

ScriptType scriptTypeFromString(String raw) {
  switch (raw) {
    case 'hiragana_only':
      return ScriptType.hiraganaOnly;
    case 'katakana_only':
      return ScriptType.katakanaOnly;
    case 'kanji_kana':
    default:
      return ScriptType.kanjiKana;
  }
}

class WordForms {
  final String? kanji;
  final String hiragana;
  final String? katakana;
  final List<String> romaji;
  final String preferredDisplay;

  const WordForms({
    required this.kanji,
    required this.hiragana,
    required this.katakana,
    required this.romaji,
    required this.preferredDisplay,
  });

  factory WordForms.fromJson(Map<String, dynamic> json) => WordForms(
        kanji: json['kanji'] as String?,
        hiragana: json['hiragana'] as String,
        katakana: json['katakana'] as String?,
        romaji: (json['romaji'] as List).map((e) => e as String).toList(),
        preferredDisplay: json['preferredDisplay'] as String,
      );
}

class WordMeanings {
  final String pt;
  final String en;
  const WordMeanings({required this.pt, required this.en});

  factory WordMeanings.fromJson(Map<String, dynamic> json) =>
      WordMeanings(pt: json['pt'] as String, en: json['en'] as String);
}

class WordContext {
  final String sentence;
  final String gapSentence;
  final String targetSlot;
  final String? note;

  const WordContext({
    required this.sentence,
    required this.gapSentence,
    required this.targetSlot,
    required this.note,
  });

  factory WordContext.fromJson(Map<String, dynamic> json) => WordContext(
        sentence: json['sentence'] as String,
        gapSentence: json['gapSentence'] as String,
        targetSlot: json['targetSlot'] as String,
        note: json['note'] as String?,
      );
}

class WordIme {
  final List<String> guidedKeys;
  final List<String> candidatePool;
  final List<String> homophones;
  final List<String> distractorKana;

  const WordIme({
    required this.guidedKeys,
    required this.candidatePool,
    required this.homophones,
    required this.distractorKana,
  });

  factory WordIme.fromJson(Map<String, dynamic> json) => WordIme(
        guidedKeys: (json['guidedKeys'] as List).map((e) => e as String).toList(),
        candidatePool: (json['candidatePool'] as List).map((e) => e as String).toList(),
        homophones: (json['homophones'] as List).map((e) => e as String).toList(),
        distractorKana: (json['distractorKana'] as List).map((e) => e as String).toList(),
      );
}

class WordHints {
  final String? radical;
  final String? note;
  const WordHints({required this.radical, required this.note});

  factory WordHints.fromJson(Map<String, dynamic> json) =>
      WordHints(radical: json['radical'] as String?, note: json['note'] as String?);
}

class WordEntry {
  final String id;
  final int lesson;
  final String jlpt;
  final String pos;
  final ScriptType scriptType;
  final WordForms forms;
  final WordMeanings meanings;
  final WordContext context;
  final WordIme ime;
  final WordHints hints;

  const WordEntry({
    required this.id,
    required this.lesson,
    required this.jlpt,
    required this.pos,
    required this.scriptType,
    required this.forms,
    required this.meanings,
    required this.context,
    required this.ime,
    required this.hints,
  });

  factory WordEntry.fromJson(Map<String, dynamic> json) => WordEntry(
        id: json['id'] as String,
        lesson: json['lesson'] as int,
        jlpt: json['jlpt'] as String,
        pos: json['pos'] as String,
        scriptType: scriptTypeFromString(json['scriptType'] as String),
        forms: WordForms.fromJson(json['forms'] as Map<String, dynamic>),
        meanings: WordMeanings.fromJson(json['meanings'] as Map<String, dynamic>),
        context: WordContext.fromJson(json['context'] as Map<String, dynamic>),
        ime: WordIme.fromJson(json['ime'] as Map<String, dynamic>),
        hints: WordHints.fromJson(json['hints'] as Map<String, dynamic>),
      );
}
