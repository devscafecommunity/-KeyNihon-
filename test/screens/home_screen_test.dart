import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:keynihon/engine/srs_scheduler.dart';
import 'package:keynihon/main.dart';

Future<void> _bootApp(WidgetTester tester, {Map<String, Object>? prefs}) async {
  SharedPreferences.setMockInitialValues(prefs ?? {});
  await tester.pumpWidget(const KeyNihonApp());
  await tester.runAsync(() async {
    await Future.delayed(const Duration(milliseconds: 50));
  });
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
      'home screen: due-review card, reset dialog and locked lessons',
      (tester) async {
    final overdueCard = SrsCardState(
      wordId: 'w_mizu_001',
      intervalDays: 1,
      repetitions: 1,
      dueAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    await _bootApp(tester, prefs: {
      'keynihon_unlocked_lesson': 1,
      'keynihon_srs_cards': jsonEncode({'w_mizu_001': overdueCard.toJson()}),
    });

    // --- due-review card navigates to /review ---
    expect(find.text('1 palavra(s) para rever'), findsOneWidget);
    await tester.tap(find.text('Rever'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Revisão'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('KeyNihon'), findsOneWidget);

    // --- reset dialog: cancel keeps progress ---
    await tester.tap(find.byIcon(Icons.restart_alt));
    await tester.pumpAndSettle();
    expect(find.text('Reiniciar progresso?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Reiniciar progresso?'), findsNothing);

    // --- reset dialog: confirm resets it ---
    await tester.tap(find.byIcon(Icons.restart_alt));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reiniciar'));
    await tester.runAsync(() async {
      await Future.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    expect(find.text('Reiniciar progresso?'), findsNothing);

    // --- locked lessons are not tappable ---
    await tester.tap(find.textContaining('Lição 2'));
    await tester.pumpAndSettle();
    expect(find.text('KeyNihon'), findsOneWidget);
  });
}
