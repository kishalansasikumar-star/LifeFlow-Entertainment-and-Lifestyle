import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeflow/models/planner_record.dart';
import 'package:lifeflow/services/firestore_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Offline activity, habit and expense changes reach Firestore after reconnect',
    (tester) async {
      await Firebase.initializeApp();
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
      final db = FirebaseFirestore.instance;
      final service = FirestoreService(user.uid);
      final activity = service.collection(RecordKind.activity).doc();
      final habit = service.collection(RecordKind.habit).doc();
      final expense = service.collection(RecordKind.expense).doc();
      final day = dateKey(DateTime.now());
      const server = GetOptions(source: Source.server);
      try {
        await habit.set({'title': 'LifeFlow test habit'});
        await activity.set({'title': 'LifeFlow test activity', 'date': day});
        await db.disableNetwork();
        final writes = [
          activity.update({'title': 'Edited offline'}),
          service.markHabit(
            PlannerRecord(
              id: habit.id,
              kind: RecordKind.habit,
              title: 'LifeFlow test habit',
            ),
            day,
            true,
          ),
          expense.set({
            'title': 'LifeFlow test ticket',
            'date': day,
            'amountCents': 1000,
            'category': 'Entertainment',
          }),
        ];
        // Wait for the local snapshots rather than the server acknowledgement.
        final local = await expense
            .snapshots()
            .firstWhere((row) => row.exists)
            .timeout(const Duration(seconds: 15));
        expect(local.data()?['amountCents'], 1000);
        expect(
          (await habit.get(
            const GetOptions(source: Source.cache),
          )).data()?['habitDays'],
          contains(day),
        );
        expect(
          (await activity.get(
            const GetOptions(source: Source.cache),
          )).data()?['title'],
          'Edited offline',
        );
        await db.enableNetwork();
        await Future.wait(writes).timeout(const Duration(seconds: 45));
        expect((await expense.get(server)).data()?['amountCents'], 1000);
        expect((await habit.get(server)).data()?['habitDays'], contains(day));
        expect((await activity.get(server)).data()?['title'], 'Edited offline');
        await db.disableNetwork();
        final deletion = expense.delete();
        await expense
            .snapshots()
            .firstWhere((row) => !row.exists)
            .timeout(const Duration(seconds: 15));
        await db.enableNetwork();
        await deletion.timeout(const Duration(seconds: 45));
        expect((await expense.get(server)).exists, isFalse);
      } finally {
        await db.enableNetwork();
        await Future.wait([
          activity.delete(),
          habit.delete(),
          expense.delete(),
        ]).timeout(const Duration(seconds: 30));
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
