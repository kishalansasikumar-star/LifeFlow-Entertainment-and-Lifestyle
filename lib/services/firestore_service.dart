import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/planner_record.dart';

class FirestoreService {
  FirestoreService(this.userId);
  final String userId;

  CollectionReference<Map<String, dynamic>> collection(RecordKind kind) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection(kind.collection);

  Stream<List<PlannerRecord>> watch(RecordKind kind) =>
      collection(kind).snapshots().map(
        (snapshot) => snapshot.docs
            .map((doc) => PlannerRecord.fromMap(doc.id, kind, doc.data()))
            .toList(),
      );

  Future<void> save(PlannerRecord record) {
    final records = collection(record.kind);
    if (record.id.isEmpty) return records.doc().set(record.formFields());
    return records.doc(record.id).update(record.formFields());
  }

  Future<void> delete(PlannerRecord record) =>
      collection(record.kind).doc(record.id).delete();

  Future<void> markComplete(PlannerRecord record, bool value) =>
      collection(record.kind).doc(record.id).update({'completed': value});

  Future<void> markHabit(PlannerRecord record, String day, bool value) =>
      collection(RecordKind.habit).doc(record.id).update({
        'habitDays': value
            ? FieldValue.arrayUnion([day])
            : FieldValue.arrayRemove([day]),
      });
}
