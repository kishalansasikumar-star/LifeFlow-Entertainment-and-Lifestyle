import '../database/app_database.dart';
import '../models/planner_record.dart';
import 'firestore_api_service.dart';

class SyncService {
  SyncService(this.database, this.api);
  final AppDatabase database;
  final FirestoreApiService api;

  Future<void> synchronise() async {
    final user = await api.auth.user();
    if (!await database.bindOwner(user.uid)) {
      throw StateError(
        'This local database belongs to a different Firebase session.',
      );
    }

    // This authenticated read checks that Firestore is actually reachable.
    await api.read(user, RecordType.activity);
    for (final change in await database.pending.read(database.db)) {
      try {
        await api.write(user, change);
        await database.pending.acknowledge(database.db, change.id);
      } catch (_) {
        await database.pending.markFailed(database.db, change.id);
        rethrow;
      }
    }

    for (final type in RecordType.values) {
      final records = await api.read(user, type);
      await database.replaceFromCloud(type, records);
    }
  }
}
