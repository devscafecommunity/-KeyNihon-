import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keynihon/engine/romaji_kana_engine.dart';
import 'package:keynihon/ui/widgets/keynihon_keyboard.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );

  testWidgets('romaji keyboard reports key taps and glows the guided key',
      (tester) async {
    final typed = <String>[];
    var backspaced = false;
    var cleared = false;
    var submitted = false;

    await tester.pumpWidget(wrap(
      KeynihonKeyboard(
        mode: InputMode.romaji,
        onKey: typed.add,
        onBackspace: () => backspaced = true,
        onClear: () => cleared = true,
        onSubmit: () => submitted = true,
        nextGuidedKey: 'm',
      ),
    ));

    expect(find.text('m'), findsOneWidget);
    expect(find.text('q'), findsOneWidget);

    await tester.tap(find.text('m'));
    await tester.pump();
    expect(typed, ['m']);

    await tester.tap(find.text('Apagar'));
    await tester.pump();
    expect(backspaced, true);

    await tester.tap(find.text('Limpar'));
    await tester.pump();
    expect(cleared, true);

    await tester.tap(find.text('Confirmar'));
    await tester.pump();
    expect(submitted, true);
  });

  testWidgets('hiragana grid reports mora taps', (tester) async {
    final typed = <String>[];
    await tester.pumpWidget(wrap(
      KeynihonKeyboard(
        mode: InputMode.hiragana,
        onKey: typed.add,
        onBackspace: () {},
        onClear: () {},
        onSubmit: () {},
      ),
    ));

    final miKey = find.text('み');
    expect(miKey, findsOneWidget);
    await tester.ensureVisible(miKey);
    await tester.pumpAndSettle();
    await tester.tap(miKey);
    await tester.pump();
    expect(typed, ['mi']);
  });

  testWidgets('katakana grid shows the long-vowel key and reports taps',
      (tester) async {
    final typed = <String>[];
    await tester.pumpWidget(wrap(
      KeynihonKeyboard(
        mode: InputMode.katakana,
        onKey: typed.add,
        onBackspace: () {},
        onClear: () {},
        onSubmit: () {},
      ),
    ));

    final longVowelKey = find.text('ー');
    expect(longVowelKey, findsOneWidget);
    await tester.ensureVisible(longVowelKey);
    await tester.pumpAndSettle();
    await tester.tap(longVowelKey);
    await tester.pump();
    expect(typed, ['-']);

    final koKey = find.text('コ');
    await tester.ensureVisible(koKey);
    await tester.pumpAndSettle();
    await tester.tap(koKey);
    await tester.pump();
    expect(typed, ['-', 'ko']);
  });
}
