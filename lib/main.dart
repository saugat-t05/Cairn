import 'package:cairn/view/dashboard_page.dart';
import 'package:cairn/view/firebase_options.dart';
import 'package:cairn/view/login_page.dart';
import 'package:cairn/view/verify_email_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Wait for Firebase to restore the saved sign-in (null means signed out).
  final user = await FirebaseAuth.instance.authStateChanges().first;
  runApp(MyApp(startPage: _startPage(user)));
}

Widget _startPage(User? user) {
  if (user == null) return const LoginPage();
  if (!user.emailVerified) return const VerifyEmailPage();
  return const DashboardPage();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.startPage});

  final Widget startPage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Cairn',
      home: startPage,
    );
  }
}