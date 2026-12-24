import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../engine/answer_validator.dart';
import '../../engine/romaji_kana_engine.dart';
import '../../engine/srs_scheduler.dart';
import '../../models/word_entry.dart';
import '../../state/app_state.dart';
import '../widgets/candidate_bar.dart';
import '../widgets/keynihon_keyboard.dart';

/// Pure-recall review session for SRS-due words: no meaning-only crutches,
/// no guided key glow — matches Level 4 in the design spec.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<WordEntry> _words = [];
  int _index = 0;
  int _correctCount = 0;
  EngineState _engine = createInitialState();
  ValidationResult? _lastResult;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = context.read<AppState>();
      setState(() {
        _words = appState.dueForReview();
        _engine = createInitialState();
      });
    });
  }

  WordEntry get _current => _words[_index];

  void _onKey(String key) => setState(() => _engine = stepRomajiEngine(_engine, key));

  void _onBackspace() => setState(() {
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
      });

  void _onClear() => setState(() => _engine = createInitialState(mode: _engine.mode));

  void _onSubmit() {
    final result = validateAnswer(_current, _engine.committedKana, _current.lesson);
    final appState = context.read<AppState>();
    final card = appState.cardFor(_current.id);
    appState.recordAnswer(_current.id, scheduleNext(card, result));
    setState(() {
      _lastResult = result;
      if (result.outcome == ValidationOutcome.exactMatch ||
          result.outcome == ValidationOutcome.validKanaFallback) {
        _correctCount++;
      }
    });
  }

  void _next() {
    if (_index + 1 >= _words.length) {
      setState(() => _done = true);
      return;
    }
    setState(() {
      _index++;
      _engine = createInitialState();
      _lastResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_words.isEmpty && !_done) {
      return Scaffold(
        appBar: AppBar(title: const Text('Revisão')),
        body: const Center(child: Text('Nada para rever agora. Bom trabalho!')),
      );
    }
    if (_done) {
      return Scaffold(
        appBar: AppBar(title: const Text('Revisão concluída')),
        body: Center(child: Text('$_correctCount / ${_words.length} certas')),
      );
    }

    final word = _current;
    return Scaffold(
      appBar: AppBar(title: Text('Revisão · ${_index + 1}/${_words.length}')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(word.meanings.pt, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_engine.committedKana}${_engine.romajiBuffer}'.isEmpty
                            ? '…'
                            : '${_engine.committedKana}${_engine.romajiBuffer}',
                        style: const TextStyle(fontSize: 26),
                      ),
                    ),
                    if (_lastResult != null) ...[
                      const SizedBox(height: 14),
                      Text(_lastResult!.feedbackPt, textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
            ),
            if (_lastResult == null)
              CandidateBar(candidates: const [], onSelect: (_) {}),
            if (_lastResult == null)
              KeynihonKeyboard(
                mode: InputMode.romaji,
                onKey: _onKey,
                onBackspace: _onBackspace,
                onClear: _onClear,
                onSubmit: _onSubmit,
              ),
            if (_lastResult != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(onPressed: _next, child: const Text('Continuar')),
              ),
          ],
        ),
      ),
    );
  }
}
