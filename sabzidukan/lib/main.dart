import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_auth/firebase_auth.dart';
import 'Screens/Splash_Screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const SabziDukanApp());
}

class SabziDukanApp extends StatelessWidget {
  const SabziDukanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SabziDukan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2D6A4F)),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}