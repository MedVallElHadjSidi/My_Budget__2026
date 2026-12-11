import 'package:flutter/material.dart';
import '../models/project.dart';
import '../models/transaction.dart';
import '../services/firestore_service.dart';
import '../widgets/error_view.dart';
import 'transaction_form.dart';

class _Totals {
  double credit = 0;
  double depense = 0;
  double get solde => credit - depense;

  void add(TransactionModel t) {
    if (t.isCredit) {
      credit += t.amount;
    } else {
      depense += t.amount;
    }
  }
}

Future<void> showCreateProjectDialog(BuildContext context) async {
  final ctrl = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Nouveau projet'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Nom du projet'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Créer')),
      ],
    ),
  );
  if (name != null && name.isNotEmpty) {
    await FirestoreService.instance.createProject(Project(name: name));
  }
}

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Projets')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Projet'),
        onPressed: () => showCreateProjectDialog(context),
      ),
      body: StreamBuilder<List<Project>>(
        stream: FirestoreService.instance.projectsStream(),
        builder: (context, projSnap) {
          if (projSnap.hasError) return ErrorView(projSnap.error);
          if (!projSnap.hasData) return const Center(child: CircularProgressIndicator());
          final projects = projSnap.data!;
          if (projects.isEmpty) {
            return const Center(child: Text('Aucun projet. Appuyez sur « + Projet » pour en créer un.'));
          }
          return StreamBuilder<List<TransactionModel>>(
            stream: FirestoreService.instance.projectTransactionsStream(),
            builder: (context, txSnap) {
              final totals = <String, _Totals>{};
              for (final t in txSnap.data ?? const <TransactionModel>[]) {
                totals.putIfAbsent(t.projectId, () => _Totals()).add(t);
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 80),
                itemCount: projects.length,
                itemBuilder: (context, i) {
                  final p = projects[i];
                  final tot = totals[p.id] ?? _Totals();
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: InkWell(
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => ProjectDetailScreen(project: p))),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.folder, color: Colors.indigo),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(p.name,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _TotalsRow(totals: tot),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _TotalsRow extends StatelessWidget {
  final _Totals totals;
  const _TotalsRow({required this.totals});

  Widget _cell(String label, double v, Color color) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
            Text(v.toStringAsFixed(2),
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _cell('Crédit', totals.credit, Colors.green[700]!),
        _cell('Dépense', totals.depense, Colors.red[700]!),
        _cell('Solde', totals.solde, totals.solde >= 0 ? Colors.blue[700]! : Colors.red[700]!),
      ],
    );
  }
}

class ProjectDetailScreen extends StatelessWidget {
  final Project project;
  const ProjectDetailScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(project.name)),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Opération'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TransactionForm(initialProjectId: project.id!)),
        ),
      ),
      body: StreamBuilder<List<TransactionModel>>(
        stream: FirestoreService.instance.projectTransactionsStream(projectId: project.id),
        builder: (context, snap) {
          if (snap.hasError) return ErrorView(snap.error);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final txs = snap.data!;
          final tot = _Totals();
          for (final t in txs) {
            tot.add(t);
          }
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(padding: const EdgeInsets.all(12), child: _TotalsRow(totals: tot)),
              ),
              const Divider(height: 1),
              Expanded(
                child: txs.isEmpty
                    ? const Center(child: Text('Aucune opération pour ce projet'))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: txs.length,
                        itemBuilder: (context, i) {
                          final t = txs[i];
                          final d = t.date.toLocal();
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: t.isCredit ? Colors.green[50] : Colors.red[50],
                              child: Icon(t.isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: t.isCredit ? Colors.green : Colors.red),
                            ),
                            title: Text(t.motif),
                            subtitle: Text('${d.day.toString().padLeft(2, '0')}/'
                                '${d.month.toString().padLeft(2, '0')}/${d.year}'),
                            trailing: Text(
                              '${t.isCredit ? '+' : '-'}${t.amount.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: t.isCredit ? Colors.green[700] : Colors.red[700],
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
