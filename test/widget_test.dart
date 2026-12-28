import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:keynihon/main.dart';

void main() {
  testWidgets('App boots and shows the KeyNihon home screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const KeyNihonApp());
    await tester.runAsync(() async {
      await Future.delayed(const Duration(milliseconds: 50));
    });
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('KeyNihon'), findsOneWidget);
  });
}
