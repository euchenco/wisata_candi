
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/main_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/sign_up_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wisata Candi',

      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          iconTheme: IconThemeData(
            color: Colors.deepPurple,
          ),
          titleTextStyle: TextStyle(
            color: Colors.deepPurple,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        colorScheme:
            ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
            ).copyWith(
              primary: Colors.deepPurple,
              surface: Colors.deepPurple.shade50,
            ),

        useMaterial3: true,
      ),

      home: MainScreen(),

      initialRoute: '/',

      routes: {
        '/homescreen': (context) => const HomeScreen(),
        '/signin': (context) => const SignInScreen(),
        '/signup': (context) => const SignUpScreen(),
      },
    );
  }
}
