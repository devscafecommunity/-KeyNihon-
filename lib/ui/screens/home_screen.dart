import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        if (appState.loading) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final dueCount = appState.dueForReview().length;
        return Scaffold(
          appBar: AppBar(
            title: const Text('KeyNihon'),
            actions: [
              IconButton(
                icon: const Icon(Icons.restart_alt),
                tooltip: 'Reiniciar progresso',
                onPressed: () => _confirmReset(context, appState),
              ),
            ],
          ),
          body: Column(
            children: [
              if (dueCount > 0)
                Card(
                  margin: const EdgeInsets.all(12),
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.refresh),
                    title: Text('$dueCount palavra(s) para rever'),
                    subtitle: const Text('Revisão espaçada (SRS)'),
                    trailing: FilledButton(
                      onPressed: () => Navigator.of(context).pushNamed('/review'),
                      child: const Text('Rever'),
                    ),
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: appState.lessonCount,
                  itemBuilder: (context, i) {
                    final lesson = i + 1;
                    final unlocked = lesson <= appState.unlockedLesson;
                    final completed = appState.completedLessons.contains(lesson);
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: completed
                              ? Colors.green
                              : unlocked
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.outlineVariant,
                          child: Icon(
                            completed
                                ? Icons.check
                                : unlocked
                                    ? Icons.play_arrow
                                    : Icons.lock,
                            color: Colors.white,
                          ),
                        ),
                        title: Text('Lição $lesson'),
                        subtitle: Text(_subtitleFor(lesson)),
                        onTap: unlocked
                            ? () => Navigator.of(context)
                                .pushNamed('/lesson', arguments: lesson)
                            : null,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _subtitleFor(int lesson) {
    if (lesson <= 2) return 'Descoberta guiada · romaji com dicas';
    if (lesson <= 5) return 'Scaffolding · hiragana';
    if (lesson <= 8) return 'Produção com pista · katakana';
    return 'Memória pura · revisão livre';
  }

  void _confirmReset(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reiniciar progresso?'),
        content: const Text('Isto apaga todas as lições concluídas e o histórico de SRS.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              appState.resetProgress();
              Navigator.pop(ctx);
            },
            child: const Text('Reiniciar'),
          ),
        ],
      ),
    );
  }
}
