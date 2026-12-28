import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:keynihon/main.dart';

Future<void> _bootApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const KeyNihonApp());
  await tester.runAsync(() async {
    await Future.delayed(const Duration(milliseconds: 50));
  });
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future.delayed(const Duration(milliseconds: 20));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
      'full lesson 1 run: type, backspace/clear, select candidates, '
      'completes the lesson and shows the score screen', (tester) async {
    await _bootApp(tester);

    expect(find.text('KeyNihon'), findsOneWidget);
    await tester.tap(find.textContaining('Lição 1'));
    await _settle(tester);

    expect(find.textContaining('Lição 1 · 1/4'), findsOneWidget);

    // --- word 1: 水 (mizu) — exercise backspace + clear before retyping ---
    await tester.tap(find.text('m'));
    await tester.pump();
    await tester.tap(find.text('Apagar')); // backspace the romaji buffer
    await tester.pump();
    await tester.tap(find.text('m'));
    await tester.tap(find.text('i'));
    await tester.tap(find.text('z'));
    await tester.tap(find.text('u'));
    await tester.pump();
    await tester.tap(find.text('Limpar')); // clear, then retype fully
    await tester.pump();
    await tester.tap(find.text('m'));
    await tester.tap(find.text('i'));
    await tester.tap(find.text('z'));
    await tester.tap(find.text('u'));
    await tester.pump();
    await tester.tap(find.text('水').last);
    await tester.pump();
    expect(find.text('Continuar'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await _settle(tester);

    // --- word 2: 火 (hi) ---
    expect(find.textContaining('Lição 1 · 2/4'), findsOneWidget);
    await tester.tap(find.text('h'));
    await tester.tap(find.text('i'));
    await tester.pump();
    await tester.tap(find.text('火').last);
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await _settle(tester);

    // --- word 3: 木 (ki) ---
    expect(find.textContaining('Lição 1 · 3/4'), findsOneWidget);
    await tester.tap(find.text('k'));
    await tester.tap(find.text('i'));
    await tester.pump();
    await tester.tap(find.text('木').last);
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await _settle(tester);

    // --- word 4: 犬 (inu) — last word, finishes the lesson ---
    expect(find.textContaining('Lição 1 · 4/4'), findsOneWidget);
    await tester.tap(find.text('i'));
    await tester.tap(find.text('n'));
    await tester.tap(find.text('u'));
    await tester.pump();
    await tester.tap(find.text('犬').last);
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await _settle(tester);

    expect(find.text('Lição 1 concluída'), findsOneWidget);
    expect(find.text('4 / 4 certas'), findsOneWidget);
    expect(find.text('100% de precisão'), findsOneWidget);

    await tester.tap(find.text('Voltar ao início'));
    await _settle(tester);

    expect(find.text('KeyNihon'), findsOneWidget);
  });
}
