import 'package:flutter_test/flutter_test.dart';

import 'package:mybudget/models/account.dart';

void main() {
  test('Account.fromMap parses balance and kind', () {
    final a = Account.fromMap('1', {'name': 'Épargne', 'kind': 'epargne', 'balance': 100.0});
    expect(a.name, 'Épargne');
    expect(a.kind, 'epargne');
    expect(a.balance, 100.0);
  });
}
