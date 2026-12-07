import 'app_database.dart';

class PendingChangesDao {
  PendingChangesDao(this.database);

  final AppDatabase database;

  Future<List<Map<String, Object?>>> pending(String owner) {
    return database.database.query(
      'pending_changes',
      where: 'owner = ?',
      whereArgs: [owner],
      orderBy: 'sequence ASC',
    );
  }

  Future<void> acknowledge(String operationId) async {
    await database.database.delete(
      'pending_changes',
      where: 'operation_id = ?',
      whereArgs: [operationId],
    );
  }
}
