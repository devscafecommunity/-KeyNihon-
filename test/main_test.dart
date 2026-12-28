import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:keynihon/main.dart';

void main() {
  testWidgets(
      'unknown routes fall back to home; /review renders with no due words',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const KeyNihonApp());
    await tester.runAsync(() async {
      await Future.delayed(const Duration(milliseconds: 50));
    });
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final homeContext = tester.element(find.byType(Scaffold).first);
    Navigator.of(homeContext).pushNamed('/this-route-does-not-exist');
    await tester.pumpAndSettle();
    expect(find.text('KeyNihon'), findsOneWidget);

    Navigator.of(homeContext).pushNamed('/review');
    await tester.pumpAndSettle();
    expect(find.text('Nada para rever agora. Bom trabalho!'), findsOneWidget);
  });
}
