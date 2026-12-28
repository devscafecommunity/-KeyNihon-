import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:keynihon/engine/srs_scheduler.dart';
import 'package:keynihon/state/app_state.dart';
import 'package:keynihon/ui/screens/review_screen.dart';

Future<AppState> _bootedAppState(WidgetTester tester,
    {Map<String, Object>? prefs}) async {
  SharedPreferences.setMockInitialValues(prefs ?? {});
  final appState = AppState();
  await tester.runAsync(() => appState.init());
  return appState;
}

Widget _wrap(AppState appState) => ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: const MaterialApp(home: ReviewScreen()),
    );

void main() {
  testWidgets('shows "nothing to review" when no card is due', (tester) async {
    final appState = await _bootedAppState(tester);
    await tester.pumpWidget(_wrap(appState));
    await tester.pump();

    expect(find.text('Nada para rever agora. Bom trabalho!'), findsOneWidget);
  });

  testWidgets(
      'reviews an overdue word (backspace/clear, kana fallback) to the done screen',
      (tester) async {
    final overdueCard = SrsCardState(
      wordId: 'w_mizu_001',
      intervalDays: 1,
      repetitions: 1,
      dueAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    final appState = await _bootedAppState(tester, prefs: {
      'keynihon_unlocked_lesson': 1,
      'keynihon_srs_cards': jsonEncode({'w_mizu_001': overdueCard.toJson()}),
    });

    await tester.pumpWidget(_wrap(appState));
    await tester.pump();
    await tester.pump(); // let the postFrameCallback populate _words

    expect(find.textContaining('Revisão · 1/1'), findsOneWidget);

    // Exercise backspace + clear before typing the real answer.
    await tester.tap(find.text('m'));
    await tester.pump();
    await tester.tap(find.text('Apagar'));
    await tester.pump();
    await tester.tap(find.text('m'));
    await tester.pump();
    await tester.tap(find.text('Limpar'));
    await tester.pump();
    expect(find.text('…'), findsOneWidget);

    for (final key in ['m', 'i', 'z', 'u']) {
      await tester.tap(find.text(key));
      await tester.pump();
    }
    await tester.tap(find.text('Confirmar'));
    await tester.pump();

    expect(find.textContaining('Em contexto natural'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pump();

    expect(find.text('Revisão concluída'), findsOneWidget);
    expect(find.text('1 / 1 certas'), findsOneWidget);
  });
}
