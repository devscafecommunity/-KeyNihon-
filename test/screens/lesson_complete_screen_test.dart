import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keynihon/ui/screens/lesson_complete_screen.dart';

void main() {
  testWidgets('shows score, percentage and pops on button tap', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const LessonCompleteScreen(
                  lesson: 3,
                  correct: 3,
                  total: 4,
                ),
              )),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Lição 3 concluída'), findsOneWidget);
    expect(find.text('3 / 4 certas'), findsOneWidget);
    expect(find.text('75% de precisão'), findsOneWidget);

    await tester.tap(find.text('Voltar ao início'));
    await tester.pumpAndSettle();

    expect(find.text('open'), findsOneWidget);
    expect(find.text('Lição 3 concluída'), findsNothing);
  });

  testWidgets('handles zero total without dividing by zero', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LessonCompleteScreen(lesson: 1, correct: 0, total: 0),
    ));

    expect(find.text('0 / 0 certas'), findsOneWidget);
    expect(find.text('0% de precisão'), findsOneWidget);
  });
}
