import 'dart:math';

import 'answer_validator.dart';

/// Per-word spaced-repetition state, SM-2 inspired but simplified to use the
/// continuous ease delta produced by [validateAnswer].
class SrsCardState {
  final String wordId;
  final double ease;
  final int intervalDays;
  final int repetitions;
  final DateTime dueAt;
  final int lapses;

  const SrsCardState({
    required this.wordId,
    this.ease = 2.3,
    this.intervalDays = 0,
    this.repetitions = 0,
    required this.dueAt,
    this.lapses = 0,
  });

  factory SrsCardState.initial(String wordId) => SrsCardState(
        wordId: wordId,
        dueAt: DateTime.now(),
      );

  SrsCardState copyWith({
    double? ease,
    int? intervalDays,
    int? repetitions,
    DateTime? dueAt,
    int? lapses,
  }) {
    return SrsCardState(
      wordId: wordId,
      ease: ease ?? this.ease,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      dueAt: dueAt ?? this.dueAt,
      lapses: lapses ?? this.lapses,
    );
  }

  Map<String, dynamic> toJson() => {
        'wordId': wordId,
        'ease': ease,
        'intervalDays': intervalDays,
        'repetitions': repetitions,
        'dueAt': dueAt.toIso8601String(),
        'lapses': lapses,
      };

  factory SrsCardState.fromJson(Map<String, dynamic> json) => SrsCardState(
        wordId: json['wordId'] as String,
        ease: (json['ease'] as num).toDouble(),
        intervalDays: json['intervalDays'] as int,
        repetitions: json['repetitions'] as int,
        dueAt: DateTime.parse(json['dueAt'] as String),
        lapses: json['lapses'] as int,
      );
}

/// Applies a validation outcome's ease delta to a card and schedules its
/// next review, loosely based on SM-2: correct answers grow the interval by
/// the ease factor, lapses reset the interval and nudge ease down further.
SrsCardState scheduleNext(SrsCardState card, ValidationResult result) {
  final newEase = max(1.3, min(3.2, card.ease + result.srsEaseDelta));
  final isSuccess = result.outcome == ValidationOutcome.exactMatch ||
      result.outcome == ValidationOutcome.validKanaFallback;

  if (!isSuccess) {
    return card.copyWith(
      ease: newEase,
      intervalDays: 0,
      repetitions: 0,
      lapses: card.lapses + 1,
      dueAt: DateTime.now().add(const Duration(minutes: 10)),
    );
  }

  final repetitions = card.repetitions + 1;
  int interval;
  if (repetitions == 1) {
    interval = 1;
  } else if (repetitions == 2) {
    interval = 3;
  } else {
    interval = (card.intervalDays * newEase).round().clamp(1, 365);
  }

  return card.copyWith(
    ease: newEase,
    intervalDays: interval,
    repetitions: repetitions,
    dueAt: DateTime.now().add(Duration(days: interval)),
  );
}
