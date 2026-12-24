import 'package:flutter/material.dart';

class LessonCompleteScreen extends StatelessWidget {
  final int lesson;
  final int correct;
  final int total;

  const LessonCompleteScreen({
    super.key,
    required this.lesson,
    required this.correct,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((correct / total) * 100).round();
    return Scaffold(
      appBar: AppBar(title: Text('Lição $lesson concluída')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.emoji_events,
                  size: 72, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text('$correct / $total certas',
                  style: Theme.of(context).textTheme.headlineMedium),
              Text('$pct% de precisão'),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: const Text('Voltar ao início'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
