import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'firebase_auth_service.dart';

class FirestoreApiService {
  FirestoreApiService(this.projectId, this.auth, this.client);

  final String projectId;
  final FirebaseAuthService auth;
  final http.Client client;

  Uri _uri(User user, String collection, [String? id]) {
    return Uri(
      scheme: 'https',
      host: 'firestore.googleapis.com',
      pathSegments: [
        'v1',
        'projects',
        projectId,
        'databases',
        '(default)',
        'documents',
        'users',
        user.uid,
        collection,
        if (id != null) id,
      ],
    );
  }

  Future<http.Response> _send(
    User user,
    String method,
    Uri uri, [
    Map<String, dynamic>? data,
  ]) async {
    Future<http.Response> send({bool refresh = false}) async {
      final token = await auth.token(user, refresh: refresh);
      final request = http.Request(method, uri);
      request.headers['Authorization'] = 'Bearer $token';
      if (data != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode({
          'fields': data.map((key, value) => MapEntry(key, _encode(value))),
        });
      }
      return client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    }

    final response = await send();
    if (response.statusCode == 401) return send(refresh: true);
    return response;
  }

  Map<String, Object?> _encode(Object? value) {
    if (value == null) return {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    if (value is String) return {'stringValue': value};
    if (value is List) {
      return {
        'arrayValue': {'values': value.map(_encode).toList()},
      };
    }
    throw FormatException('Unsupported record field: ${value.runtimeType}');
  }

  Object? _decode(Map<String, dynamic> value) {
    if (value.containsKey('nullValue')) return null;
    if (value.containsKey('booleanValue')) return value['booleanValue'] as bool;
    if (value.containsKey('integerValue')) {
      return int.parse(value['integerValue'] as String);
    }
    if (value.containsKey('doubleValue')) return value['doubleValue'] as num;
    if (value.containsKey('stringValue')) return value['stringValue'] as String;
    if (value['arrayValue'] case final Map<String, dynamic> array) {
      final values = array['values'] as List? ?? [];
      return values
          .map((item) => _decode(item as Map<String, dynamic>))
          .toList();
    }
    throw const FormatException('Unsupported Firestore field.');
  }

  void _check(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Firestore request failed (HTTP ${response.statusCode}).',
      );
    }
  }

  Future<List<Map<String, dynamic>>> read(User user, String collection) async {
    final records = <Map<String, dynamic>>[];
    String? pageToken;
    do {
      final uri = _uri(user, collection).replace(
        queryParameters: {
          'pageSize': '100',
          if (pageToken != null) 'pageToken': pageToken,
        },
      );
      final response = await _send(user, 'GET', uri);
      _check(response);
      // Decode the entire result before saving it locally.
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      for (final document in body['documents'] as List? ?? []) {
        final fields = document['fields'] as Map<String, dynamic>? ?? {};
        records.add({
          ...fields.map(
            (key, value) =>
                MapEntry(key, _decode(value as Map<String, dynamic>)),
          ),
          'id': (document['name'] as String).split('/').last,
        });
      }
      pageToken = body['nextPageToken'] as String?;
    } while (pageToken != null && pageToken.isNotEmpty);
    return records;
  }

  Future<void> write(
    User user,
    String collection,
    String id,
    String operation,
    Map<String, dynamic>? data,
  ) async {
    final document = _uri(user, collection, id);
    if (operation == 'delete') {
      final response = await _send(user, 'DELETE', document);
      if (response.statusCode != 404) _check(response);
      return;
    }
    if (operation == 'create') {
      final response = await _send(
        user,
        'POST',
        _uri(user, collection).replace(queryParameters: {'documentId': id}),
        data,
      );
      // The same stable ID is used if a previous response was lost.
      if (response.statusCode != 409) _check(response);
      return;
    }
    if (operation != 'update') throw ArgumentError.value(operation);
    _check(
      await _send(
        user,
        'PATCH',
        document.replace(queryParameters: {'currentDocument.exists': 'true'}),
        data,
      ),
    );
  }
}
