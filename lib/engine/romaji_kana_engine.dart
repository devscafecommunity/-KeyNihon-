/// Deterministic Romaji -> Kana conversion engine for KeyNihon.
///
/// Ported from the KeyNihon design spec: longest-match state machine over a
/// pending romaji buffer, with explicit handling for sokuon (double
/// consonants), the syllabic ん/ン, and yōon digraphs.
library;

enum InputMode { romaji, hiragana, katakana }

const Map<String, String> kHiraganaTable = {
  // Digraphs (yōon / extended)
  'kya': 'きゃ', 'kyu': 'きゅ', 'kyo': 'きょ',
  'sha': 'しゃ', 'shu': 'しゅ', 'sho': 'しょ',
  'cha': 'ちゃ', 'chu': 'ちゅ', 'cho': 'ちょ',
  'nya': 'にゃ', 'nyu': 'にゅ', 'nyo': 'にょ',
  'hya': 'ひゃ', 'hyu': 'ひゅ', 'hyo': 'ひょ',
  'mya': 'みゃ', 'myu': 'みゅ', 'myo': 'みょ',
  'rya': 'りゃ', 'ryu': 'りゅ', 'ryo': 'りょ',
  'gya': 'ぎゃ', 'gyu': 'ぎゅ', 'gyo': 'ぎょ',
  'ja': 'じゃ', 'ju': 'じゅ', 'jo': 'じょ',
  'bya': 'びゃ', 'byu': 'びゅ', 'byo': 'びょ',
  'pya': 'ぴゃ', 'pyu': 'ぴゅ', 'pyo': 'ぴょ',
  'fa': 'ふぁ', 'fi': 'ふぃ', 'fe': 'ふぇ', 'fo': 'ふぉ',
  'thi': 'てぃ',
  // Basic syllables
  'a': 'あ', 'i': 'い', 'u': 'う', 'e': 'え', 'o': 'お',
  'ka': 'か', 'ki': 'き', 'ku': 'く', 'ke': 'け', 'ko': 'こ',
  'sa': 'さ', 'shi': 'し', 'su': 'す', 'se': 'せ', 'so': 'そ',
  'ta': 'た', 'chi': 'ち', 'tsu': 'つ', 'te': 'て', 'to': 'と',
  'na': 'な', 'ni': 'に', 'nu': 'ぬ', 'ne': 'ね', 'no': 'の',
  'ha': 'は', 'hi': 'ひ', 'fu': 'ふ', 'he': 'へ', 'ho': 'ほ',
  'ma': 'ま', 'mi': 'み', 'mu': 'む', 'me': 'め', 'mo': 'も',
  'ya': 'や', 'yu': 'ゆ', 'yo': 'よ',
  'ra': 'ら', 'ri': 'り', 'ru': 'る', 're': 'れ', 'ro': 'ろ',
  'wa': 'わ', 'wo': 'を',
  'ga': 'が', 'gi': 'ぎ', 'gu': 'ぐ', 'ge': 'げ', 'go': 'ご',
  'za': 'ざ', 'ji': 'じ', 'zu': 'ず', 'ze': 'ぜ', 'zo': 'ぞ',
  'da': 'だ', 'di': 'ぢ', 'du': 'づ', 'de': 'で', 'do': 'ど',
  'ba': 'ば', 'bi': 'び', 'bu': 'ぶ', 'be': 'べ', 'bo': 'ぼ',
  'pa': 'ぱ', 'pi': 'ぴ', 'pu': 'ぷ', 'pe': 'ぺ', 'po': 'ぽ',
  "n'": 'ん',
};

final Map<String, String> kKatakanaTable = {
  for (final entry in kHiraganaTable.entries) entry.key: hiraganaToKatakana(entry.value),
};

final int kMaxRomajiLen =
    kHiraganaTable.keys.map((k) => k.length).reduce((a, b) => a > b ? a : b);

String hiraganaToKatakana(String kana) {
  final buffer = StringBuffer();
  for (final rune in kana.runes) {
    if (rune >= 0x3041 && rune <= 0x3096) {
      buffer.writeCharCode(rune + 0x60);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

String katakanaToHiragana(String kana) {
  final buffer = StringBuffer();
  for (final rune in kana.runes) {
    if (rune >= 0x30A1 && rune <= 0x30F6) {
      buffer.writeCharCode(rune - 0x60);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

String? _lookupKana(String token, InputMode mode) {
  if (mode == InputMode.katakana) {
    if (kKatakanaTable.containsKey(token)) return kKatakanaTable[token];
    if (kHiraganaTable.containsKey(token)) {
      return hiraganaToKatakana(kHiraganaTable[token]!);
    }
    return null;
  }
  return kHiraganaTable[token];
}

bool _isSokuonPair(String a, String b) {
  if (a != b) return false;
  return RegExp(r'^[bcdfghjklmpqrstvwxyz]$').hasMatch(a) && a != 'n';
}

bool _hasPrefixMatch(String buffer) {
  if (buffer == 'n' || buffer == "n'") return true;
  if (buffer.length == 1 && RegExp(r'^[bcdfghjklmpqrstvwxyz]$').hasMatch(buffer)) {
    return true;
  }
  return kHiraganaTable.keys.any((key) => key.startsWith(buffer));
}

String _flushPendingBuffer(String buffer, InputMode mode) {
  final nChar = mode == InputMode.katakana ? 'ン' : 'ん';
  if (buffer == 'n' || buffer == "n'") return nChar;
  return _lookupKana(buffer, mode) ?? buffer;
}

class EngineState {
  final InputMode mode;
  final String romajiBuffer;
  final String committedKana;
  final String? selectedCandidate;
  final int guidedStepIndex;

  const EngineState({
    required this.mode,
    this.romajiBuffer = '',
    this.committedKana = '',
    this.selectedCandidate,
    this.guidedStepIndex = 0,
  });

  EngineState copyWith({
    InputMode? mode,
    String? romajiBuffer,
    String? committedKana,
    String? selectedCandidate,
    bool clearSelectedCandidate = false,
    int? guidedStepIndex,
  }) {
    return EngineState(
      mode: mode ?? this.mode,
      romajiBuffer: romajiBuffer ?? this.romajiBuffer,
      committedKana: committedKana ?? this.committedKana,
      selectedCandidate:
          clearSelectedCandidate ? null : (selectedCandidate ?? this.selectedCandidate),
      guidedStepIndex: guidedStepIndex ?? this.guidedStepIndex,
    );
  }
}

EngineState createInitialState({InputMode mode = InputMode.romaji}) {
  return EngineState(mode: mode);
}

/// Feeds a single keystroke/token into the Romaji-to-Kana state machine.
EngineState stepRomajiEngine(EngineState state, String rawKey) {
  final key = rawKey.toLowerCase();
  final sokuonChar = state.mode == InputMode.katakana ? 'ッ' : 'っ';
  final nChar = state.mode == InputMode.katakana ? 'ン' : 'ん';

  if (state.mode != InputMode.romaji) {
    // Direct kana mode: each key is a whole mora token from the grid
    // (e.g. "ka", "shi", "n'"), not an individual QWERTY letter.
    if (key == '-' && state.mode == InputMode.katakana) {
      return state.copyWith(
        committedKana: state.committedKana + 'ー',
        clearSelectedCandidate: true,
      );
    }
    final kana = _lookupKana(key, state.mode) ?? rawKey;
    return state.copyWith(
      committedKana: state.committedKana + kana,
      clearSelectedCandidate: true,
    );
  }

  if (key == '-' && state.romajiBuffer.isEmpty) {
    return state.copyWith(
      committedKana: state.committedKana + 'ー',
      clearSelectedCandidate: true,
    );
  }

  var buffer = state.romajiBuffer + key;
  var committed = state.committedKana;

  // 1. Explicit n' flush
  if (buffer.endsWith("n'")) {
    final prefix = buffer.substring(0, buffer.length - 2);
    if (prefix.isNotEmpty) committed += _flushPendingBuffer(prefix, state.mode);
    committed += nChar;
    return state.copyWith(
      romajiBuffer: '',
      committedKana: committed,
      clearSelectedCandidate: true,
    );
  }

  // 2. Double 'n' -> flush first as ん, keep second n pending (e.g. "konna").
  if (buffer.length >= 2 &&
      buffer[buffer.length - 2] == 'n' &&
      buffer[buffer.length - 1] == 'n') {
    final beforePair = buffer.substring(0, buffer.length - 2);
    if (beforePair.isNotEmpty) committed += _flushPendingBuffer(beforePair, state.mode);
    committed += nChar;
    return state.copyWith(
      romajiBuffer: 'n',
      committedKana: committed,
      clearSelectedCandidate: true,
    );
  }

  // 3. Sokuon (double consonants except n)
  if (buffer.length >= 2) {
    final prev = buffer[buffer.length - 2];
    final curr = buffer[buffer.length - 1];
    if (_isSokuonPair(prev, curr)) {
      final beforePair = buffer.substring(0, buffer.length - 2);
      if (beforePair.isNotEmpty) committed += _flushPendingBuffer(beforePair, state.mode);
      committed += sokuonChar;
      return state.copyWith(
        romajiBuffer: curr,
        committedKana: committed,
        clearSelectedCandidate: true,
      );
    }
  }

  // 4. Longest-match lookup
  for (var len = buffer.length < kMaxRomajiLen ? buffer.length : kMaxRomajiLen;
      len >= 1;
      len--) {
    final slice = buffer.substring(buffer.length - len);
    final match = _lookupKana(slice, state.mode);
    if (match != null) {
      final leftover = buffer.substring(0, buffer.length - len);
      if (leftover == 'n') {
        committed += nChar;
      } else if (leftover.isNotEmpty) {
        committed += _flushPendingBuffer(leftover, state.mode);
      }
      committed += match;
      return state.copyWith(
        romajiBuffer: '',
        committedKana: committed,
        clearSelectedCandidate: true,
      );
    }
  }

  // 4. Syllabic 'n' disambiguation before non-vowel / non-y consonant
  if (buffer.length >= 2 &&
      buffer[0] == 'n' &&
      RegExp(r'^[bcdfghjklmpqrstvwxz]$').hasMatch(buffer[1]) &&
      buffer[1] != 'y') {
    committed += nChar;
    buffer = buffer.substring(1);
  }

  // Guard against unrecoverable garbage buffers.
  if (!_hasPrefixMatch(buffer)) {
    return state.copyWith(
      romajiBuffer: key,
      committedKana: committed,
      clearSelectedCandidate: true,
    );
  }

  return state.copyWith(
    romajiBuffer: buffer,
    committedKana: committed,
    clearSelectedCandidate: true,
  );
}

/// Flushes remaining buffer on submit/space (e.g. trailing 'n' -> 'ん').
EngineState flushEngine(EngineState state) {
  if (state.romajiBuffer.isEmpty) return state;
  final flushed = _flushPendingBuffer(state.romajiBuffer, state.mode);
  return state.copyWith(romajiBuffer: '', committedKana: state.committedKana + flushed);
}
