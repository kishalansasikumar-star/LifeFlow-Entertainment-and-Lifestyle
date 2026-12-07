import '../database/app_database.dart';
import '../models/activity_model.dart';

class ActivityRepository {
  ActivityRepository(this.database);

  static const localOwner = 'installation';
  static const collection = 'activities';
  final AppDatabase database;

  Future<List<Activity>> read() async {
    final rows = await database.read(localOwner, collection);
    return rows.map(Activity.fromJson).toList()
      ..sort((first, second) => first.start.compareTo(second.start));
  }

  Future<void> save(Activity activity, {required bool isNew}) {
    return database.change(
      owner: localOwner,
      collection: collection,
      documentId: activity.id,
      operation: isNew ? 'create' : 'update',
      data: activity.toJson(),
    );
  }

  Future<void> delete(String id) {
    return database.change(
      owner: localOwner,
      collection: collection,
      documentId: id,
      operation: 'delete',
    );
  }
}
