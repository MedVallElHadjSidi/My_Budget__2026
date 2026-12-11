import 'package:flutter/material.dart';
import '../models/account.dart';
import '../services/firestore_service.dart';

class AccountForm extends StatefulWidget {
  const AccountForm({super.key});

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _balanceCtrl = TextEditingController(text: '0');
  String _kind = 'normal';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau compte')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Nom du compte'),
                validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _kind,
                decoration: const InputDecoration(labelText: 'Type de compte'),
                items: const [
                  DropdownMenuItem(value: 'normal', child: Text('Compte normal')),
                  DropdownMenuItem(value: 'epargne', child: Text('Compte épargne')),
                ],
                onChanged: (v) => setState(() => _kind = v ?? 'normal'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _balanceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Solde initial'),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Requis';
                  if (double.tryParse(v.replaceAll(',', '.')) == null) return 'Nombre invalide';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  final balance = double.tryParse(_balanceCtrl.text.replaceAll(',', '.')) ?? 0;
                  final account = Account(name: _nameCtrl.text, kind: _kind, balance: balance);
                  await FirestoreService.instance.createAccount(account);
                  if (!mounted) return;
                  Navigator.pop(context);
                },
                child: const Text('Créer le compte'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
