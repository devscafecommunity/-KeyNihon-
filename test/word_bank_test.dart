import 'package:flutter_test/flutter_test.dart';
import 'package:keynihon/data/word_bank_repository.dart';
import 'package:keynihon/engine/romaji_kana_engine.dart';
import 'package:keynihon/models/word_entry.dart';

void main() {
  testWidgets('word bank loads, has no duplicate ids, covers lessons 1-40',
      (tester) async {
    late final List<WordEntry> words;
    await tester.runAsync(() async {
      words = await WordBankRepository().loadAll();
    });

    expect(words.length, greaterThanOrEqualTo(150));

    final ids = words.map((w) => w.id).toSet();
    expect(ids.length, words.length, reason: 'word ids must be unique');

    final lessonsPresent = words.map((w) => w.lesson).toSet();
    for (var lesson = 1; lesson <= 40; lesson++) {
      expect(lessonsPresent, contains(lesson),
          reason: 'lesson $lesson has no words');
    }
  });

  test("gen'in (原因) apostrophe-guided romaji produces げんいん, not げに", () {
    var state = createInitialState();
    for (final key in ['g', 'e', 'n', "'", 'i', 'n']) {
      state = stepRomajiEngine(state, key);
    }
    state = flushEngine(state);
    expect(state.committedKana, 'げんいん');
  });
}
