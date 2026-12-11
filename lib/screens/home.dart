import 'package:flutter/material.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../services/firestore_service.dart';
import '../widgets/error_view.dart';
import 'account_form.dart';
import 'projects.dart';
import 'transaction_form.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedAccountId;
  String _filterType = '';

  static const _typeLabels = {'marche': 'Marché', 'boubou': 'Boubou', 'enfant': 'Enfant'};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MyBudget'),
        actions: [
          IconButton(
            icon: const Icon(Icons.folder),
            tooltip: 'Projets',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProjectsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.add_business),
            tooltip: 'Nouveau compte',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountForm())),
          ),
        ],
      ),
      body: StreamBuilder<List<Account>>(
        stream: FirestoreService.instance.accountsStream(),
        builder: (context, snap) {
          if (snap.hasError) return ErrorView(snap.error);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final accounts = snap.data!;
          if (accounts.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Aucun compte pour le moment.'),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Créer un compte'),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountForm())),
                  ),
                ],
              ),
            );
          }

          if (_selectedAccountId == null || !accounts.any((a) => a.id == _selectedAccountId)) {
            _selectedAccountId = accounts.first.id;
          }
          final selected = accounts.firstWhere((a) => a.id == _selectedAccountId);

          final soldeCourant = accounts.where((a) => a.kind == 'normal').fold<double>(0, (s, a) => s + a.balance);
          final soldeEpargne = accounts.where((a) => a.kind == 'epargne').fold<double>(0, (s, a) => s + a.balance);

          return Column(
            children: [
              _buildSummaryRow(soldeCourant, soldeEpargne),
              SizedBox(
                height: 130,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  children: accounts
                      .map((a) => _AccountCard(
                            account: a,
                            selected: a.id == _selectedAccountId,
                            onTap: () => setState(() {
                              _selectedAccountId = a.id;
                              _filterType = '';
                            }),
                          ))
                      .toList(),
                ),
              ),
              if (selected.kind == 'normal') ...[
                const Divider(height: 1),
                _buildTypeTotals(selected.id!),
              ],
              const Divider(height: 1),
              Expanded(
                child: StreamBuilder<List<TransactionModel>>(
                  stream: FirestoreService.instance
                      .transactionsStream(selected.id!, typeFilter: _filterType.isEmpty ? null : _filterType),
                  builder: (context, snap) {
                    if (snap.hasError) return ErrorView(snap.error);
                    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                    final txs = snap.data!;
                    if (txs.isEmpty) return const Center(child: Text('Aucune opération'));
                    return ListView.builder(
                      itemCount: txs.length,
                      itemBuilder: (context, i) {
                        final t = txs[i];
                        final typeLabel = t.type.isNotEmpty ? _typeLabels[t.type] ?? t.type : null;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: t.isCredit ? Colors.green[50] : Colors.red[50],
                            child: Icon(t.isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                                color: t.isCredit ? Colors.green : Colors.red),
                          ),
                          title: Text(t.motif),
                          subtitle: Text(
                            typeLabel != null ? '$typeLabel · ${_formatDate(t.date)}' : _formatDate(t.date),
                          ),
                          trailing: Text(
                            '${t.isCredit ? '+' : '-'}${t.amount.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: t.isCredit ? Colors.green[700] : Colors.red[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: Builder(builder: (context) {
        return FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('Opération'),
          onPressed: () async {
            final accounts = await FirestoreService.instance.accountsStream().first;
            if (_selectedAccountId == null) return;
            final account = accounts.firstWhere((a) => a.id == _selectedAccountId);
            if (!context.mounted) return;
            await Navigator.push(context, MaterialPageRoute(builder: (_) => TransactionForm(account: account)));
          },
        );
      }),
    );
  }

  Widget _buildSummaryRow(double soldeCourant, double soldeEpargne) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: _SummaryCard(
              label: 'Solde courant',
              amount: soldeCourant,
              color: Colors.blue,
              icon: Icons.account_balance_wallet,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryCard(
              label: 'Épargne',
              amount: soldeEpargne,
              color: Colors.teal,
              icon: Icons.savings,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeTotals(String accountId) {
    return StreamBuilder<List<TransactionModel>>(
      stream: FirestoreService.instance.transactionsStream(accountId),
      builder: (context, snap) {
        if (snap.hasError) return ErrorView(snap.error);
        if (!snap.hasData) return const SizedBox(height: 48);
        final txs = snap.data!.where((t) => !t.isCredit && t.type.isNotEmpty);
        final totals = <String, double>{};
        for (final t in txs) {
          totals[t.type] = (totals[t.type] ?? 0) + t.amount;
        }
        if (totals.isEmpty) return const SizedBox(height: 8);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Wrap(
            spacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Tous'),
                selected: _filterType.isEmpty,
                onSelected: (_) => setState(() => _filterType = ''),
              ),
              for (final type in totals.keys)
                ChoiceChip(
                  label: Text('${_typeLabels[type] ?? type} · ${totals[type]!.toStringAsFixed(0)}'),
                  selected: _filterType == type,
                  onSelected: (_) => setState(() => _filterType = _filterType == type ? '' : type),
                ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime d) {
    final local = d.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;

  const _SummaryCard({required this.label, required this.amount, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 12, color: color)),
                  Text(amount.toStringAsFixed(2), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final Account account;
  final bool selected;
  final VoidCallback onTap;

  const _AccountCard({required this.account, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isEpargne = account.kind == 'epargne';
    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: selected ? Colors.blue[50] : null,
        shape: selected
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.blue))
            : null,
        child: SizedBox(
          width: 200,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(isEpargne ? Icons.savings : Icons.account_balance_wallet, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(account.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(isEpargne ? 'Épargne' : 'Normal', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                const Spacer(),
                Text('Solde: ${account.balance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
