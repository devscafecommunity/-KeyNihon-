import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/word_entry.dart';

class WordBankRepository {
  List<WordEntry>? _cache;

  Future<List<WordEntry>> loadAll() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/word_bank.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final words = (json['words'] as List)
        .map((e) => WordEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    words.sort((a, b) => a.lesson.compareTo(b.lesson));
    _cache = words;
    return words;
  }

  Future<List<WordEntry>> wordsForLesson(int lesson) async {
    final all = await loadAll();
    return all.where((w) => w.lesson == lesson).toList();
  }

  Future<int> lessonCount() async {
    final all = await loadAll();
    if (all.isEmpty) return 0;
    return all.map((w) => w.lesson).reduce((a, b) => a > b ? a : b);
  }
}
