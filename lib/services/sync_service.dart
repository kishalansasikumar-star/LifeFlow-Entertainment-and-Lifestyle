import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../database/app_database.dart';
import '../models/planner_record.dart';
import 'firestore_api_service.dart';

class SyncService {
  SyncService(this.database, this.api);
  final AppDatabase database;
  final FirestoreApiService api;

  Future<User> _user() async {
    final user = await api.auth.user().timeout(const Duration(seconds: 12));
    if (!await database.bindOwner(user.uid)) {
      throw StateError(
        'This local database belongs to a different Firebase session.',
      );
    }

    return user;
  }

  Future<void> saveOnline(PlannerRecord record, String operation) async {
    final user = await _user();
    await _sendPending(user);
    await api.writeRecord(user, record, operation);
  }

  static bool canDefer(Object error) =>
      error is TimeoutException ||
      error is SocketException ||
      error is http.ClientException ||
      (error is FirestoreRequestException && error.retryable) ||
      (error is FirebaseAuthException &&
          error.code == 'network-request-failed');

  Future<void> _sendPending(User user) async {
    for (final change in await database.pending.read(database.db)) {
      try {
        await api.write(user, change);
        await database.pending.acknowledge(database.db, change.id);
      } catch (_) {
        await database.pending.markFailed(database.db, change.id);
        rethrow;
      }
    }
  }

  Future<void> synchronise() async {
    final user = await _user();
    await _sendPending(user);
    for (final type in RecordType.values) {
      final records = await api.read(user, type);
      await database.replaceFromCloud(type, records);
    }
  }
}
