import 'package:flutter/material.dart';
import '../models/account.dart';
import '../models/project.dart';
import '../models/transaction.dart';
import '../services/firestore_service.dart';

class TransactionForm extends StatefulWidget {
  final Account account;
  const TransactionForm({super.key, required this.account});

  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _motifCtrl = TextEditingController();
  late bool _isCredit;
  String _type = '';
  String _projectId = '';

  bool get _isEpargne => widget.account.kind == 'epargne';

  @override
  void initState() {
    super.initState();
    // Pour l'épargne on part du principe qu'on vient créditer.
    _isCredit = _isEpargne;
  }

  String get _motifLabel {
    if (_isCredit) return "D'où vient cet argent ?";
    return 'Motif du débit';
  }

  @override
  Widget build(BuildContext context) {
    final showType = !_isEpargne && !_isCredit;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.account.name} — Nouvelle opération')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Montant'),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Requis';
                  if (double.tryParse(v.replaceAll(',', '.')) == null) return 'Nombre invalide';
                  return null;
                },
              ),
              const SizedBox(height: 8),
              if (_isEpargne)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    avatar: Icon(Icons.arrow_downward, size: 18, color: Colors.green),
                    label: Text('Crédit (versement épargne)'),
                  ),
                )
              else
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Crédit'), icon: Icon(Icons.arrow_downward)),
                    ButtonSegment(value: false, label: Text('Débit'), icon: Icon(Icons.arrow_upward)),
                  ],
                  selected: {_isCredit},
                  onSelectionChanged: (s) => setState(() {
                    _isCredit = s.first;
                    if (_isCredit) _type = '';
                  }),
                ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _motifCtrl,
                decoration: InputDecoration(labelText: _motifLabel),
                validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
              ),
              if (showType) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _type.isEmpty ? null : _type,
                  decoration: const InputDecoration(labelText: 'Type de dépense'),
                  items: const [
                    DropdownMenuItem(value: 'marche', child: Text('Marché')),
                    DropdownMenuItem(value: 'boubou', child: Text('Boubou')),
                    DropdownMenuItem(value: 'enfant', child: Text('Enfant')),
                  ],
                  onChanged: (v) => setState(() => _type = v ?? ''),
                  validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                ),
              ],
              const SizedBox(height: 8),
              StreamBuilder<List<Project>>(
                stream: FirestoreService.instance.projectsStream(),
                builder: (context, snap) {
                  final projects = snap.data ?? const <Project>[];
                  return DropdownButtonFormField<String>(
                    value: _projectId,
                    decoration: const InputDecoration(labelText: 'Projet (optionnel)'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Aucun projet')),
                      for (final p in projects) DropdownMenuItem(value: p.id!, child: Text(p.name)),
                    ],
                    onChanged: (v) => setState(() => _projectId = v ?? ''),
                  );
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  final amt = double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;
                  final tx = TransactionModel(
                    accountId: widget.account.id!,
                    amount: amt,
                    isCredit: _isCredit,
                    motif: _motifCtrl.text,
                    type: showType ? _type : '',
                    date: DateTime.now(),
                    projectId: _projectId,
                  );
                  await FirestoreService.instance.addTransaction(tx);
                  if (!mounted) return;
                  Navigator.pop(context);
                },
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
