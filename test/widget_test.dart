import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:keynihon/main.dart';

void main() {
  testWidgets('App boots and shows the KeyNihon home screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const KeyNihonApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('KeyNihon'), findsOneWidget);
  });
}
