import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keynihon/ui/widgets/candidate_bar.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('renders nothing when candidates is empty', (tester) async {
    await tester.pumpWidget(wrap(
      CandidateBar(candidates: const [], onSelect: (_) {}),
    ));
    expect(find.byType(SizedBox), findsWidgets);
    expect(find.byType(ListView), findsNothing);
  });

  testWidgets('renders a card per candidate and reports taps', (tester) async {
    String? selected;
    await tester.pumpWidget(wrap(
      CandidateBar(
        candidates: const ['水', '火', '木'],
        highlighted: '水',
        onSelect: (c) => selected = c,
      ),
    ));

    expect(find.text('水'), findsOneWidget);
    expect(find.text('火'), findsOneWidget);
    expect(find.text('木'), findsOneWidget);

    await tester.tap(find.text('火'));
    await tester.pump();
    expect(selected, '火');
  });
}
