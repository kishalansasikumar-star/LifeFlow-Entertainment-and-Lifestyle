import 'dart:convert';

import '../database/pending_changes_dao.dart';
import 'firebase_auth_service.dart';
import 'firestore_api_service.dart';

class SyncService {
  SyncService(this.auth, this.api, this.queue, this.localOwner);

  final FirebaseAuthService auth;
  final FirestoreApiService api;
  final PendingChangesDao queue;
  final String localOwner;
  Future<void>? _running;

  Future<void> sync() async {
    final run = _running ??= _sendPending();
    try {
      await run;
    } finally {
      if (identical(_running, run)) _running = null;
    }
  }

  Future<void> _sendPending() async {
    final user = await auth.user();
    while (true) {
      final pending = await queue.pending(localOwner);
      if (pending.isEmpty) break;
      for (final change in pending) {
        final data = change['data'] as String?;
        await api.write(
          user,
          change['collection'] as String,
          change['document_id'] as String,
          change['operation'] as String,
          data == null ? null : jsonDecode(data) as Map<String, dynamic>,
        );
        await queue.acknowledge(change['operation_id'] as String);
      }
    }
    final database = queue.database;
    final revision = database.revision;
    final remoteActivities = await api.read(user, 'activities');
    await database.replaceFromCloud(
      owner: localOwner,
      collection: 'activities',
      expectedRevision: revision,
      records: remoteActivities,
    );
  }
}
