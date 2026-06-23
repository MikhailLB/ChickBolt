import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/loading_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ChickBoltApp());
}

class ChickBoltApp extends StatelessWidget {
  const ChickBoltApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chick Bolt',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFC107),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF120A22),
      ),
      home: const LoadingScreen(),
    );
  }
}

/// Locks the app to portrait. Called once the loading screen finishes so that
/// the loading art can still be shown in both orientations beforehand.
Future<void> lockPortrait() async {
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
}

/// Allows every orientation (used while the loading screen is visible).
Future<void> allowAllOrientations() async {
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}
