import 'package:cloud_firestore/cloud_firestore.dart';

class CloudSyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> initialize() async {
    // Firebase is initialized in main() and this service is intentionally lightweight.
    await _firestore.enableNetwork();
  }

  Future<void> syncExpense(Map<String, dynamic> expense) async {
    await _firestore.collection('expenses').add(expense);
  }
}
