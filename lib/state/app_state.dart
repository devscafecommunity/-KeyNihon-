import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/word_bank_repository.dart';
import '../engine/srs_scheduler.dart';
import '../models/word_entry.dart';

/// App-wide progress state: completed lessons, per-word SRS cards and the
/// currently unlocked lesson. Persisted locally via SharedPreferences.
class AppState extends ChangeNotifier {
  final WordBankRepository repository = WordBankRepository();

  List<WordEntry> _allWords = [];
  int _lessonCount = 0;
  int _unlockedLesson = 1;
  final Set<int> _completedLessons = {};
  final Map<String, SrsCardState> _srsCards = {};
  bool _loading = true;

  bool get loading => _loading;
  int get unlockedLesson => _unlockedLesson;
  int get lessonCount => _lessonCount;
  Set<int> get completedLessons => _completedLessons;
  List<WordEntry> get allWords => _allWords;

  static const _prefsUnlocked = 'keynihon_unlocked_lesson';
  static const _prefsCompleted = 'keynihon_completed_lessons';
  static const _prefsSrs = 'keynihon_srs_cards';

  Future<void> init() async {
    _allWords = await repository.loadAll();
    _lessonCount = await repository.lessonCount();

    final prefs = await SharedPreferences.getInstance();
    _unlockedLesson = prefs.getInt(_prefsUnlocked) ?? 1;
    final completed = prefs.getStringList(_prefsCompleted) ?? [];
    _completedLessons.addAll(completed.map(int.parse));

    final srsRaw = prefs.getString(_prefsSrs);
    if (srsRaw != null) {
      final decoded = jsonDecode(srsRaw) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        _srsCards[entry.key] = SrsCardState.fromJson(entry.value as Map<String, dynamic>);
      }
    }

    _loading = false;
    notifyListeners();
  }

  List<WordEntry> wordsForLesson(int lesson) =>
      _allWords.where((w) => w.lesson == lesson).toList();

  SrsCardState cardFor(String wordId) =>
      _srsCards[wordId] ?? SrsCardState.initial(wordId);

  /// Words whose SRS due date has passed, across all unlocked lessons.
  List<WordEntry> dueForReview() {
    final now = DateTime.now();
    return _allWords.where((w) {
      if (w.lesson > _unlockedLesson) return false;
      final card = _srsCards[w.id];
      if (card == null) return false; // never studied -> not a "review"
      return !card.dueAt.isAfter(now) && card.repetitions > 0;
    }).toList();
  }

  Future<void> recordAnswer(String wordId, SrsCardState updatedCard) async {
    _srsCards[wordId] = updatedCard;
    notifyListeners();
    await _persistSrs();
  }

  Future<void> completeLesson(int lesson) async {
    _completedLessons.add(lesson);
    if (lesson == _unlockedLesson && lesson < _lessonCount) {
      _unlockedLesson = lesson + 1;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefsUnlocked, _unlockedLesson);
    await prefs.setStringList(
        _prefsCompleted, _completedLessons.map((e) => e.toString()).toList());
  }

  Future<void> _persistSrs() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_srsCards.map((key, value) => MapEntry(key, value.toJson())));
    await prefs.setString(_prefsSrs, encoded);
  }

  Future<void> resetProgress() async {
    _unlockedLesson = 1;
    _completedLessons.clear();
    _srsCards.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsUnlocked);
    await prefs.remove(_prefsCompleted);
    await prefs.remove(_prefsSrs);
  }
}
