import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:keynihon/engine/answer_validator.dart';
import 'package:keynihon/engine/srs_scheduler.dart';
import 'package:keynihon/state/app_state.dart';

void main() {
  Future<AppState> bootedAppState(WidgetTester tester,
      {Map<String, Object>? prefs}) async {
    SharedPreferences.setMockInitialValues(prefs ?? {});
    final appState = AppState();
    await tester.runAsync(() => appState.init());
    return appState;
  }

  testWidgets('init loads the real word bank and defaults progress',
      (tester) async {
    final appState = await bootedAppState(tester);

    expect(appState.loading, false);
    expect(appState.lessonCount, greaterThanOrEqualTo(40));
    expect(appState.unlockedLesson, 1);
    expect(appState.completedLessons, isEmpty);
    expect(appState.wordsForLesson(1), isNotEmpty);
    expect(appState.wordsForLesson(1).first.lesson, 1);
  });

  testWidgets('init restores persisted unlocked lesson, completed set and SRS cards',
      (tester) async {
    final persistedCard = SrsCardState(
      wordId: 'w_mizu_001',
      ease: 2.6,
      intervalDays: 3,
      repetitions: 2,
      dueAt: DateTime(2026, 1, 1),
      lapses: 1,
    );
    final appState = await bootedAppState(tester, prefs: {
      'keynihon_unlocked_lesson': 5,
      'keynihon_completed_lessons': ['1', '2', '3', '4'],
      'keynihon_srs_cards': jsonEncode({'w_mizu_001': persistedCard.toJson()}),
    });

    expect(appState.unlockedLesson, 5);
    expect(appState.completedLessons, {1, 2, 3, 4});
    final restored = appState.cardFor('w_mizu_001');
    expect(restored.ease, 2.6);
    expect(restored.intervalDays, 3);
    expect(restored.repetitions, 2);
    expect(restored.lapses, 1);
  });

  testWidgets('cardFor returns a fresh initial card for an unseen word',
      (tester) async {
    final appState = await bootedAppState(tester);
    final card = appState.cardFor('never_seen');
    expect(card.wordId, 'never_seen');
    expect(card.repetitions, 0);
    expect(card.intervalDays, 0);
  });

  testWidgets('completeLesson unlocks the next lesson and persists it',
      (tester) async {
    final appState = await bootedAppState(tester);
    await tester.runAsync(() => appState.completeLesson(1));

    expect(appState.completedLessons.contains(1), true);
    expect(appState.unlockedLesson, 2);

    // Completing an already-unlocked-but-not-current lesson should not
    // move the unlock pointer backwards or skip ahead unexpectedly.
    await tester.runAsync(() => appState.completeLesson(1));
    expect(appState.unlockedLesson, 2);
  });

  testWidgets('recordAnswer stores the card and dueForReview filters correctly',
      (tester) async {
    final appState = await bootedAppState(tester);
    final word = appState.wordsForLesson(1).first;

    // Not studied yet -> never due.
    expect(appState.dueForReview(), isEmpty);

    final result = validateAnswer(word, word.forms.preferredDisplay, 1);
    final scheduled = scheduleNext(appState.cardFor(word.id), result);
    await tester.runAsync(() => appState.recordAnswer(word.id, scheduled));

    expect(appState.cardFor(word.id).repetitions, 1);
    // Freshly scheduled -> due date is in the future, so not due yet.
    expect(appState.dueForReview(), isEmpty);

    // Force a due-in-the-past card to confirm the lesson-unlock + repetitions
    // guard in dueForReview.
    final overdue = scheduled.copyWith(
      dueAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    await tester.runAsync(() => appState.recordAnswer(word.id, overdue));
    expect(appState.dueForReview().map((w) => w.id), contains(word.id));
  });

  testWidgets('resetProgress clears unlocked lesson, completed set and SRS cards',
      (tester) async {
    final appState = await bootedAppState(tester);
    await tester.runAsync(() => appState.completeLesson(1));
    final word = appState.wordsForLesson(1).first;
    await tester.runAsync(() => appState.recordAnswer(
          word.id,
          SrsCardState.initial(word.id).copyWith(repetitions: 1),
        ));

    await tester.runAsync(() => appState.resetProgress());

    expect(appState.unlockedLesson, 1);
    expect(appState.completedLessons, isEmpty);
    expect(appState.cardFor(word.id).repetitions, 0);
  });
}
