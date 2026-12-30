import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'splash_screen.dart';
import 'core/theme/app_theme.dart';
import 'login_signup_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Run both initializations concurrently — they are independent and
  // this alone cuts the sequential blocking time roughly in half.
  await Future.wait([
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    NotificationService().init(),
  ]);

  runApp(const ReMindApp());
}

class ReMindApp extends StatelessWidget {
  const ReMindApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReMind',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,

      home: const SplashScreen(),

      routes: {'/login': (context) => const LoginSignupScreen()},
    );
  }
}
