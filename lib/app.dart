import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

class FaceSecureApp extends StatelessWidget {
  const FaceSecureApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FaceSecure',
      debugShowCheckedModeBanner: false,
      
      // Modern Material 3 light theme definition
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A), // Clean Premium Blue
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      
      // Modern Material 3 dark theme definition
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B82F6), // Premium Blue
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      
      // Automatically toggle theme based on device system theme settings
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
