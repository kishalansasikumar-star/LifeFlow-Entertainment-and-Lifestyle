import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/activity_model.dart';
import '../repositories/activity_repository.dart';
import '../services/sync_service.dart';

class ActivityViewModel extends ChangeNotifier {
  ActivityViewModel(this.repository, this.syncService);

  final ActivityRepository repository;
  final SyncService syncService;

  List<Activity> activities = [];
  bool loading = true;
  String? error;
  String? syncMessage;
  bool _disposed = false;

  Future<void> load() async {
    try {
      activities = await repository.read();
      error = null;
    } catch (_) {
      error = 'Could not load local activities.';
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> save(Activity activity, {required bool isNew}) async {
    await repository.save(activity, isNew: isNew);
    await load();
    unawaited(sync());
  }

  Future<void> delete(String id) async {
    await repository.delete(id);
    await load();
    unawaited(sync());
  }

  Future<void> sync() async {
    try {
      await syncService.sync();
      await load();
      syncMessage = 'Activities synced';
    } catch (_) {
      syncMessage = 'Cloud sync unavailable. Local changes are saved.';
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
