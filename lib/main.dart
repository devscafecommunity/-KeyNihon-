import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/app_state.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/lesson_complete_screen.dart';
import 'ui/screens/lesson_screen.dart';
import 'ui/screens/review_screen.dart';

void main() {
  runApp(const KeyNihonApp());
}

class KeyNihonApp extends StatelessWidget {
  const KeyNihonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: MaterialApp(
        title: 'KeyNihon',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFBF1E2E)),
          useMaterial3: true,
          brightness: Brightness.light,
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFBF1E2E),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
          brightness: Brightness.dark,
        ),
        initialRoute: '/',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/':
              return MaterialPageRoute(builder: (_) => const HomeScreen());
            case '/lesson':
              final lesson = settings.arguments as int;
              return MaterialPageRoute(builder: (_) => LessonScreen(lesson: lesson));
            case '/review':
              return MaterialPageRoute(builder: (_) => const ReviewScreen());
            case '/lesson-complete':
              final args = settings.arguments as Map<String, dynamic>;
              return MaterialPageRoute(
                builder: (_) => LessonCompleteScreen(
                  lesson: args['lesson'] as int,
                  correct: args['correct'] as int,
                  total: args['total'] as int,
                ),
              );
            default:
              return MaterialPageRoute(builder: (_) => const HomeScreen());
          }
        },
      ),
    );
  }
}
