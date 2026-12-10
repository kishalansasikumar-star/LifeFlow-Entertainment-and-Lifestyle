import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../database/pending_changes_dao.dart';
import '../firebase_options.dart';
import '../models/planner_record.dart';
import 'firebase_auth_service.dart';

class FirestoreRequestException implements Exception {
  const FirestoreRequestException(this.statusCode);

  final int statusCode;

  bool get retryable =>
      statusCode == 408 || statusCode == 429 || statusCode >= 500;

  @override
  String toString() => 'Firestore request failed (HTTP $statusCode).';
}

class FirestoreApiService {
  FirestoreApiService(this.auth);
  final FirebaseAuthService auth;
  final _client = http.Client();

  Uri _uri(
    User user,
    RecordType type, {
    String? id,
    Map<String, String>? query,
  }) {
    return Uri(
      scheme: 'https',
      host: 'firestore.googleapis.com',
      pathSegments: [
        'v1',
        'projects',
        firebaseOptions.projectId,
        'databases',
        '(default)',
        'documents',
        'users',
        user.uid,
        type.collection,
        ?id,
      ],
      queryParameters: query,
    );
  }

  Future<http.Response> _request(
    User user,
    String method,
    Uri uri, [
    String? body,
  ]) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      final token = await auth
          .token(user, refresh: attempt == 1)
          .timeout(const Duration(seconds: 12));
      final request = http.Request(method, uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..headers['Content-Type'] = 'application/json';
      if (body != null) request.body = body;
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 401 || attempt == 1) return response;
    }
    throw StateError('Firebase session expired.');
  }

  Future<List<PlannerRecord>> read(User user, RecordType type) async {
    final records = <PlannerRecord>[];
    String? nextPage;
    do {
      final response = await _request(
        user,
        'GET',
        _uri(user, type, query: {'pageSize': '100', 'pageToken': ?nextPage}),
      );
      _check(response);
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final documents = json['documents'] as List<dynamic>? ?? [];
      for (final item in documents) {
        final document = item as Map<String, dynamic>;
        final id = (document['name'] as String).split('/').last;
        final fields = document['fields'] as Map<String, dynamic>? ?? {};
        records.add(
          PlannerRecord.fromJson(
            id,
            type,
            fields.map((key, value) {
              final data = value as Map<String, dynamic>;
              if (data.containsKey('integerValue')) {
                return MapEntry(
                  key,
                  int.parse(data['integerValue'].toString()),
                );
              }
              if (data.containsKey('doubleValue')) {
                return MapEntry(key, data['doubleValue']);
              }
              return MapEntry(key, data['stringValue'] as String);
            }),
          ),
        );
      }
      nextPage = json['nextPageToken'] as String?;
    } while (nextPage != null && nextPage.isNotEmpty);
    return records;
  }

  Future<void> write(User user, PendingChange change) async {
    await writeRecord(user, change.record, change.operation);
  }

  Future<void> writeRecord(
    User user,
    PlannerRecord record,
    String operation,
  ) async {
    final document = _uri(user, record.type, id: record.id);
    if (operation == 'delete') {
      final response = await _request(user, 'DELETE', document);
      // An already absent document also satisfies a repeated deletion.
      if (response.statusCode != 404) _check(response);
      return;
    }

    final body = jsonEncode({
      'fields': record.toJson().map((key, value) {
        if (value is int) {
          return MapEntry(key, {'integerValue': value.toString()});
        }
        if (value is double) return MapEntry(key, {'doubleValue': value});
        return MapEntry(key, {'stringValue': value.toString()});
      }),
    });
    if (operation == 'create') {
      final response = await _request(
        user,
        'POST',
        _uri(user, record.type, query: {'documentId': record.id}),
        body,
      );
      if (response.statusCode != 409) {
        _check(response);
        return;
      }
    }

    // The same document ID is reused on retry. Pending local edits take priority.
    _check(await _request(user, 'PATCH', document, body));
  }

  void _check(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FirestoreRequestException(response.statusCode);
    }
  }
}
