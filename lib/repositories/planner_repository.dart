import '../database/app_database.dart';
import '../models/planner_record.dart';

class PlannerRepository {
  PlannerRepository(this.database);
  final AppDatabase database;

  Future<List<PlannerRecord>> read(RecordType type) => database.records(type);

  Future<void> save(PlannerRecord record, {required bool creating}) =>
      database.change(record, creating ? 'create' : 'update');

  Future<void> delete(PlannerRecord record) =>
      database.change(record, 'delete');

  Future<int> pendingCount() async =>
      (await database.pending.read(database.db)).length;
}
