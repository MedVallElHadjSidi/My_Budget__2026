import 'package:flutter/material.dart';
import '../models/account.dart';
import '../models/project.dart';
import '../models/transaction.dart';
import '../services/firestore_service.dart';

/// Formulaire d'opération.
/// - [account] : compte imposé (depuis l'accueil). Si null, l'utilisateur choisit le compte.
/// - [initialProjectId] : projet présélectionné (depuis l'écran d'un projet).
class TransactionForm extends StatefulWidget {
  final Account? account;
  final String initialProjectId;
  const TransactionForm({super.key, this.account, this.initialProjectId = ''});

  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _motifCtrl = TextEditingController();
  Account? _account;
  late bool _isCredit;
  String _type = '';
  late String _projectId;
  DateTime _date = DateTime.now();
  bool _saving = false;

  bool get _isEpargne => _account?.kind == 'epargne';

  @override
  void initState() {
    super.initState();
    _account = widget.account;
    _projectId = widget.initialProjectId;
    // Pour l'épargne on part du principe qu'on vient créditer.
    _isCredit = _isEpargne;
  }

  void _selectAccount(Account a) {
    setState(() {
      _account = a;
      if (_isEpargne) {
        _isCredit = true;
        _type = '';
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    final now = DateTime.now();
    // On garde l'heure actuelle pour conserver l'ordre des opérations d'une même journée.
    setState(() => _date = DateTime(picked.year, picked.month, picked.day, now.hour, now.minute, now.second));
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _save(bool showType) async {
    if (!_formKey.currentState!.validate() || _account == null) return;
    setState(() => _saving = true);
    final amt = double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;
    final tx = TransactionModel(
      accountId: _account!.id!,
      amount: amt,
      isCredit: _isCredit,
      motif: _motifCtrl.text,
      type: showType ? _type : '',
      date: _date,
      projectId: _projectId,
    );
    final navigator = Navigator.of(context);
    await FirestoreService.instance.addTransaction(tx);
    if (!mounted) return;
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final showType = _account != null && !_isEpargne && !_isCredit;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.account != null ? '${widget.account!.name} — Nouvelle opération' : 'Nouvelle opération'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(12.0),
          children: [
            if (widget.account == null) ...[
              StreamBuilder<List<Account>>(
                stream: FirestoreService.instance.accountsStream(),
                builder: (context, snap) {
                  final accounts = snap.data ?? const <Account>[];
                  return DropdownButtonFormField<String>(
                    initialValue: _account?.id,
                    decoration: const InputDecoration(labelText: 'Compte'),
                    items: [
                      for (final a in accounts)
                        DropdownMenuItem(
                          value: a.id!,
                          child: Text('${a.name} (${a.kind == 'epargne' ? 'Épargne' : 'Normal'})'),
                        ),
                    ],
                    onChanged: (id) {
                      final a = accounts.where((x) => x.id == id);
                      if (a.isNotEmpty) _selectAccount(a.first);
                    },
                    validator: (v) => v == null ? 'Choisissez un compte' : null,
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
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
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Date', suffixIcon: Icon(Icons.calendar_today)),
                child: Text(_formatDate(_date)),
              ),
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
              decoration: InputDecoration(labelText: _isCredit ? "D'où vient cet argent ?" : 'Motif du débit'),
              validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
            ),
            if (showType) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _type.isEmpty ? null : _type,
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
                final known = _projectId.isEmpty || projects.any((p) => p.id == _projectId);
                return DropdownButtonFormField<String>(
                  key: ValueKey('projects-${projects.length}'),
                  initialValue: known ? _projectId : '',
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
              onPressed: _saving ? null : () => _save(showType),
              child: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
