class TransactionModel {
  final String? id;
  final String accountId;
  final double amount;
  final bool isCredit;
  final String motif; // where the credit/debit comes from
  final String type; // marche, boubou, enfant, or ''
  final DateTime date;
  final String projectId; // '' si aucun projet

  TransactionModel({
    this.id,
    required this.accountId,
    required this.amount,
    required this.isCredit,
    required this.motif,
    required this.type,
    required this.date,
    this.projectId = '',
  });

  Map<String, dynamic> toMap() => {
        'accountId': accountId,
        'amount': amount,
        'isCredit': isCredit,
        'motif': motif,
        'type': type,
        'date': date.toIso8601String(),
        'projectId': projectId,
      };

  factory TransactionModel.fromMap(String id, Map<String, dynamic> m) => TransactionModel(
        id: id,
        accountId: (m['accountId'] ?? '') as String,
        amount: (m['amount'] ?? 0).toDouble(),
        isCredit: (m['isCredit'] ?? false) as bool,
        motif: (m['motif'] ?? '') as String,
        type: (m['type'] ?? '') as String,
        date: DateTime.parse((m['date'] ?? DateTime.now().toIso8601String()) as String),
        projectId: (m['projectId'] ?? '') as String,
      );
}
