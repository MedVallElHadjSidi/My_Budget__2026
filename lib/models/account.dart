class Account {
  final String? id;
  final String name;
  final String kind; // 'epargne' or 'normal'
  final double balance;

  Account({this.id, required this.name, required this.kind, required this.balance});

  Map<String, dynamic> toMap() => {
        'name': name,
        'kind': kind,
        'balance': balance,
      };

  factory Account.fromMap(String id, Map<String, dynamic> m) => Account(
        id: id,
        name: (m['name'] ?? '') as String,
        kind: (m['kind'] ?? 'normal') as String,
        balance: (m['balance'] ?? 0).toDouble(),
      );
}
