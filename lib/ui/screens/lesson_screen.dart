import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../engine/answer_validator.dart';
import '../../engine/romaji_kana_engine.dart';
import '../../engine/srs_scheduler.dart';
import '../../models/word_entry.dart';
import '../../state/app_state.dart';
import '../widgets/candidate_bar.dart';
import '../widgets/keynihon_keyboard.dart';

/// Lesson level, driving the andaime (scaffolding) described in the design
/// doc: Level 1 (guided) -> Level 4 (pure recall / SRS-like).
enum LessonLevel { guided, scaffolded, hinted, pureRecall }

LessonLevel levelForLesson(int lesson) {
  if (lesson <= 2) return LessonLevel.guided;
  if (lesson <= 5) return LessonLevel.scaffolded;
  if (lesson <= 8) return LessonLevel.hinted;
  return LessonLevel.pureRecall;
}

class LessonScreen extends StatefulWidget {
  final int lesson;
  const LessonScreen({super.key, required this.lesson});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  List<WordEntry> _words = [];
  int _index = 0;
  int _correctCount = 0;
  EngineState _engine = createInitialState();
  List<String> _candidates = [];
  ValidationResult? _lastResult;
  bool _showAnswerBar = false;

  late LessonLevel _level;

  @override
  void initState() {
    super.initState();
    _level = levelForLesson(widget.lesson);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadWords());
  }

  void _loadWords() {
    final appState = context.read<AppState>();
    setState(() {
      _words = appState.wordsForLesson(widget.lesson);
      _resetEngineForCurrentWord();
    });
  }

  WordEntry get _current => _words[_index];

  InputMode get _initialModeForCurrentWord {
    switch (_current.scriptType) {
      case ScriptType.hiraganaOnly:
        return _level == LessonLevel.guided ? InputMode.romaji : InputMode.hiragana;
      case ScriptType.katakanaOnly:
        return InputMode.katakana;
      case ScriptType.kanjiKana:
        return InputMode.romaji;
    }
  }

  void _resetEngineForCurrentWord() {
    _engine = createInitialState(mode: _initialModeForCurrentWord);
    _lastResult = null;
    _showAnswerBar = false;
    _updateCandidates();
  }

  void _updateCandidates() {
    _candidates = filterCandidates(_current, _engine.committedKana, widget.lesson);
  }

  String? get _nextGuidedKey {
    if (_level != LessonLevel.guided) return null;
    final guided = _current.ime.guidedKeys;
    final typed = _engine.romajiBuffer.length +
        (_engine.committedKana.isEmpty ? 0 : _countRomajiConsumed());
    if (typed >= guided.length) return null;
    return guided[typed];
  }

  int _countRomajiConsumed() {
    // Heuristic: count guided key letters already folded into committedKana.
    // Good enough for the glow hint; exactness is not safety-critical here.
    final totalGuided = _current.ime.guidedKeys.join().length;
    final consumedRatio =
        _engine.committedKana.isEmpty ? 0 : (_engine.committedKana.length);
    return consumedRatio.clamp(0, totalGuided);
  }

  void _onKey(String key) {
    setState(() {
      _engine = stepRomajiEngine(_engine, key);
      _updateCandidates();
    });
  }

  void _onBackspace() {
    setState(() {
      if (_engine.romajiBuffer.isNotEmpty) {
        _engine = _engine.copyWith(
          romajiBuffer: _engine.romajiBuffer.substring(0, _engine.romajiBuffer.length - 1),
        );
      } else if (_engine.committedKana.isNotEmpty) {
        _engine = _engine.copyWith(
          committedKana:
              _engine.committedKana.substring(0, _engine.committedKana.length - 1),
        );
      }
      _updateCandidates();
    });
  }

  void _onClear() {
    setState(() {
      _engine = createInitialState(mode: _engine.mode);
      _updateCandidates();
    });
  }

  void _onSubmit() {
    _grade(_engine.committedKana);
  }

  void _onCandidateSelected(String candidate) {
    _grade(candidate);
  }

  void _grade(String input) {
    final result = validateAnswer(_current, input, widget.lesson);
    final appState = context.read<AppState>();
    final card = appState.cardFor(_current.id);
    final updated = scheduleNext(card, result);
    appState.recordAnswer(_current.id, updated);

    setState(() {
      _lastResult = result;
      _showAnswerBar = true;
      if (result.outcome == ValidationOutcome.exactMatch ||
          result.outcome == ValidationOutcome.validKanaFallback) {
        _correctCount++;
      }
    });
  }

  void _next() {
    if (_index + 1 >= _words.length) {
      context.read<AppState>().completeLesson(widget.lesson);
      Navigator.of(context).pushReplacementNamed(
        '/lesson-complete',
        arguments: {
          'lesson': widget.lesson,
          'correct': _correctCount,
          'total': _words.length,
        },
      );
      return;
    }
    setState(() {
      _index++;
      _resetEngineForCurrentWord();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_words.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final word = _current;
    final showMeaningOnly = _level == LessonLevel.pureRecall;
    final showRomajiHint = _level == LessonLevel.guided;

    return Scaffold(
      appBar: AppBar(title: Text('Lição ${widget.lesson} · ${_index + 1}/${_words.length}')),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(value: (_index) / _words.length),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(word.meanings.pt,
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text(word.meanings.en,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontStyle: FontStyle.italic)),
                    const SizedBox(height: 12),
                    if (!showMeaningOnly)
                      Text(word.context.gapSentence,
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center),
                    if (showRomajiHint) ...[
                      const SizedBox(height: 8),
                      Text('romaji: ${word.forms.romaji.first}',
                          style: TextStyle(color: Theme.of(context).colorScheme.outline)),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(minWidth: 160),
                      child: Text(
                        _engine.committedKana.isEmpty && _engine.romajiBuffer.isEmpty
                            ? '…'
                            : '${_engine.committedKana}${_engine.romajiBuffer}',
                        style: const TextStyle(fontSize: 26),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (_lastResult != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _feedbackColor(_lastResult!.outcome, context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(_lastResult!.feedbackPt, textAlign: TextAlign.center),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (!_showAnswerBar)
              CandidateBar(
                candidates: _candidates,
                highlighted: _level == LessonLevel.guided ? word.forms.preferredDisplay : null,
                onSelect: _onCandidateSelected,
              ),
            if (_showAnswerBar)
              Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(onPressed: _next, child: const Text('Continuar')),
              ),
            if (!_showAnswerBar)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KeynihonKeyboard(
                  mode: _engine.mode,
                  onKey: _onKey,
                  onBackspace: _onBackspace,
                  onClear: _onClear,
                  onSubmit: _onSubmit,
                  nextGuidedKey: _nextGuidedKey,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _feedbackColor(ValidationOutcome outcome, BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    switch (outcome) {
      case ValidationOutcome.exactMatch:
        return scheme.primaryContainer;
      case ValidationOutcome.validKanaFallback:
        return scheme.secondaryContainer;
      case ValidationOutcome.homophoneSwap:
      case ValidationOutcome.typoOrBufferErr:
        return scheme.tertiaryContainer;
      case ValidationOutcome.wrongWord:
        return scheme.errorContainer;
    }
  }
}
