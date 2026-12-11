import 'package:flutter/material.dart';

/// Affiche une erreur Firestore au lieu de laisser un spinner tourner indéfiniment.
class ErrorView extends StatelessWidget {
  final Object? error;
  const ErrorView(this.error, {super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 8),
            Text('Erreur de chargement :\n$error', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
