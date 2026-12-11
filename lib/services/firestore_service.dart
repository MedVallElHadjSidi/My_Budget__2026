import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/account.dart';
import '../models/project.dart';
import '../models/transaction.dart';

class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Account>> accountsStream() {
    return _db.collection('accounts').snapshots().map((snap) => snap.docs
        .map((d) => Account.fromMap(d.id, d.data()))
        .toList());
  }

  Future<DocumentReference> createAccount(Account a) {
    return _db.collection('accounts').add(a.toMap());
  }

  Stream<List<TransactionModel>> transactionsStream(String accountId, {String? typeFilter}) {
    // Filtre par type et tri par date faits côté client : évite d'avoir à créer
    // des index composites Firestore (sinon la requête échoue avec FAILED_PRECONDITION).
    return _db.collection('transactions').where('accountId', isEqualTo: accountId).snapshots().map((s) {
      var list = s.docs.map((d) => TransactionModel.fromMap(d.id, d.data())).toList();
      if (typeFilter != null && typeFilter.isNotEmpty) {
        list = list.where((t) => t.type == typeFilter).toList();
      }
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  // ---- Projets ----

  Stream<List<Project>> projectsStream() {
    return _db.collection('projects').orderBy('name').snapshots().map((snap) => snap.docs
        .map((d) => Project.fromMap(d.id, d.data()))
        .toList());
  }

  Future<DocumentReference> createProject(Project p) {
    return _db.collection('projects').add(p.toMap());
  }

  /// Toutes les opérations rattachées à un projet (quel qu'il soit).
  Stream<List<TransactionModel>> projectTransactionsStream({String? projectId}) {
    final Query q = projectId != null
        ? _db.collection('transactions').where('projectId', isEqualTo: projectId)
        : _db.collection('transactions').where('projectId', isGreaterThan: '');
    return q.snapshots().map((s) {
      final list = s.docs
          .map((d) => TransactionModel.fromMap(d.id, d.data() as Map<String, dynamic>))
          .toList();
      // tri côté client pour éviter un index composite Firestore
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  Future<void> addTransaction(TransactionModel t) async {
    final txRef = _db.collection('transactions').doc();
    await txRef.set(t.toMap());
    // update account balance
    final accRef = _db.collection('accounts').doc(t.accountId);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(accRef);
      double current = 0;
      if (snapshot.exists) {
        current = (snapshot.get('balance') ?? 0).toDouble();
      }
      final newBalance = t.isCredit ? current + t.amount : current - t.amount;
      transaction.update(accRef, {'balance': newBalance});
    });
  }
}
