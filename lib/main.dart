import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'screens/home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  String? authError;
  // Connexion anonyme automatique : requise par les règles Firestore.
  if (FirebaseAuth.instance.currentUser == null) {
    try {
      await FirebaseAuth.instance.signInAnonymously();
    } on FirebaseAuthException catch (e) {
      authError = e.code == 'admin-restricted-operation' || e.code == 'operation-not-allowed'
          ? "La connexion anonyme n'est pas activée dans Firebase.\n\n"
              'Console Firebase › Authentication › Mode de connexion › Anonyme › Activer.'
          : 'Connexion à Firebase impossible (${e.code}).\n${e.message ?? ''}';
    }
  }
  runApp(MyApp(authError: authError));
}

class MyApp extends StatelessWidget {
  final String? authError;
  const MyApp({super.key, this.authError});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyBudget',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: authError == null ? const HomeScreen() : _AuthErrorScreen(message: authError!),
    );
  }
}

class _AuthErrorScreen extends StatelessWidget {
  final String message;
  const _AuthErrorScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MyBudget')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
