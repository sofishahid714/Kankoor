import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models.dart';

class FirebaseBackend extends ChangeNotifier {
  FirebaseBackend({
    HttpClient? httpClient,
    String apiKey = _defaultApiKey,
    String projectId = _defaultProjectId,
  }) : _httpClient = httpClient ?? HttpClient(),
       _apiKey = apiKey,
       _projectId = projectId;

  static const _defaultApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _defaultProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );

  final HttpClient _httpClient;
  final String _apiKey;
  final String _projectId;
  FirebaseUser? _user;
  String? _idToken;
  String? _refreshToken;

  bool get isConfigured => _apiKey.isNotEmpty && _projectId.isNotEmpty;
  bool get isSignedIn => _user != null && _idToken != null;
  FirebaseUser? get currentUser => _user;

  Future<void> createAccount({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _requireConfiguration();
    final response = await _request(
      _authUri('accounts:signUp'),
      method: 'POST',
      body: {
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
    );
    _setSession(response, displayName: displayName.trim());

    final updated = await _request(
      _authUri('accounts:update'),
      method: 'POST',
      body: {
        'idToken': _idToken,
        'displayName': displayName.trim(),
        'returnSecureToken': true,
      },
    );
    _setSession(updated, displayName: displayName.trim());
    notifyListeners();
    await _writeProfile(displayName.trim());
  }

  Future<void> signIn({required String email, required String password}) async {
    _requireConfiguration();
    final response = await _request(
      _authUri('accounts:signInWithPassword'),
      method: 'POST',
      body: {
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
    );
    _setSession(response);
    notifyListeners();
  }

  void signOut() {
    _user = null;
    _idToken = null;
    _refreshToken = null;
    notifyListeners();
  }

  Future<List<QuizQuestion>> listQuestions(String subject) async {
    final documents = await _listDocuments('questions');
    final questions =
        documents
            .where(
              (document) =>
                  _readString(_documentFields(document), 'subject') == subject,
            )
            .map(_questionFromDocument)
            .toList()
          ..sort((a, b) => a.topic.compareTo(b.topic));
    return questions;
  }

  Future<QuizQuestion> saveQuestion(
    String subject,
    QuizQuestion question,
  ) async {
    _requireSignedIn();
    final id = question.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    final uri = question.id == null
        ? _firestoreUri('questions', {'documentId': id})
        : _firestoreUri('questions/$id');
    await _request(
      uri,
      method: question.id == null ? 'POST' : 'PATCH',
      authenticated: true,
      body: {'fields': _questionFields(subject, question)},
    );
    notifyListeners();
    return question.copyWith(id: id);
  }

  Future<void> deleteQuestion(String id) async {
    _requireSignedIn();
    await _request(
      _firestoreUri('questions/$id'),
      method: 'DELETE',
      authenticated: true,
    );
    notifyListeners();
  }

  Future<void> saveQuizResult({
    required String subject,
    required int correct,
    required int total,
  }) async {
    _requireSignedIn();
    final user = _user!;
    final id = '${user.id}_${DateTime.now().microsecondsSinceEpoch}';
    await _request(
      _firestoreUri('scores', {'documentId': id}),
      method: 'POST',
      authenticated: true,
      body: {
        'fields': {
          'uid': _stringValue(user.id),
          'displayName': _stringValue(user.displayName),
          'subject': _stringValue(subject),
          'correct': _integerValue(correct),
          'total': _integerValue(total),
          'xp': _integerValue(correct * 10),
          'createdAt': {
            'timestampValue': DateTime.now().toUtc().toIso8601String(),
          },
        },
      },
    );
    notifyListeners();
  }

  Future<List<LeaderboardEntry>> loadLeaderboard() async {
    final documents = await _listDocuments('scores');
    final totals = <String, Map<String, Object>>{};
    for (final document in documents) {
      final fields = _documentFields(document);
      final uid = _readString(fields, 'uid');
      if (uid.isEmpty) continue;
      final entry = totals.putIfAbsent(
        uid,
        () => {
          'displayName': _readString(fields, 'displayName'),
          'xp': 0,
          'quizzes': 0,
        },
      );
      entry['xp'] = (entry['xp'] as int) + _readInt(fields, 'xp');
      entry['quizzes'] = (entry['quizzes'] as int) + 1;
    }

    final entries =
        totals.entries
            .map(
              (entry) => LeaderboardEntry(
                userId: entry.key,
                displayName: entry.value['displayName'] as String,
                xp: entry.value['xp'] as int,
                quizzes: entry.value['quizzes'] as int,
              ),
            )
            .toList()
          ..sort((a, b) => b.xp.compareTo(a.xp));
    return entries;
  }

  Future<void> _writeProfile(String displayName) async {
    final user = _user!;
    await _request(
      _firestoreUri('profiles/${user.id}'),
      method: 'PATCH',
      authenticated: true,
      body: {
        'fields': {
          'uid': _stringValue(user.id),
          'email': _stringValue(user.email),
          'displayName': _stringValue(displayName),
        },
      },
    );
  }

  Future<List<Map<String, dynamic>>> _listDocuments(String collection) async {
    _requireConfiguration();
    final documents = <Map<String, dynamic>>[];
    String? pageToken;
    do {
      final query = <String, String>{'pageSize': '100'};
      if (pageToken != null) query['pageToken'] = pageToken;
      final response = await _request(
        _firestoreUri(collection, query),
        authenticated: _idToken != null,
      );
      final page = response['documents'];
      if (page is List) {
        documents.addAll(
          page.whereType<Map>().map(
            (document) => Map<String, dynamic>.from(document),
          ),
        );
      }
      pageToken = response['nextPageToken'] as String?;
    } while (pageToken != null && pageToken.isNotEmpty);
    return documents;
  }

  QuizQuestion _questionFromDocument(Map<String, dynamic> document) {
    final fields = _documentFields(document);
    final translationsValue = fields['translations'];
    final translationFields =
        translationsValue is Map && translationsValue['mapValue'] is Map
        ? Map<String, dynamic>.from(
            (translationsValue['mapValue'] as Map)['fields'] as Map? ?? {},
          )
        : <String, dynamic>{};
    final translations = <String, QuestionTranslation>{};
    for (final entry in translationFields.entries) {
      final value = entry.value;
      if (value is! Map || value['mapValue'] is! Map) continue;
      final localizedFields = Map<String, dynamic>.from(
        (value['mapValue'] as Map)['fields'] as Map? ?? {},
      );
      translations[entry.key] = QuestionTranslation(
        topic: _readString(localizedFields, 'topic'),
        prompt: _readString(localizedFields, 'prompt'),
        answers: _readStrings(localizedFields, 'answers'),
        explanation: _readString(localizedFields, 'explanation'),
      );
    }
    final name = document['name'] as String? ?? '';
    return QuizQuestion(
      id: name.split('/').last,
      topic: _readString(fields, 'topic'),
      prompt: _readString(fields, 'prompt'),
      answers: _readStrings(fields, 'answers'),
      correctIndex: _readInt(fields, 'correctIndex'),
      explanation: _readString(fields, 'explanation'),
      translations: translations,
    );
  }

  List<String> _readStrings(Map<String, dynamic> fields, String name) {
    final value = fields[name];
    final arrayValue = value is Map ? value['arrayValue'] : null;
    final values = arrayValue is Map
        ? arrayValue['values'] as List? ?? const []
        : const [];
    return values
        .whereType<Map>()
        .map((item) => item['stringValue'])
        .whereType<String>()
        .toList();
  }

  Map<String, dynamic> _questionFields(String subject, QuizQuestion question) {
    final translations = <String, dynamic>{};
    for (final entry in question.translations.entries) {
      translations[entry.key] = {
        'mapValue': {
          'fields': {
            'topic': _stringValue(entry.value.topic),
            'prompt': _stringValue(entry.value.prompt),
            'answers': _arrayValue(entry.value.answers),
            'explanation': _stringValue(entry.value.explanation),
          },
        },
      };
    }
    return {
      'subject': _stringValue(subject),
      'topic': _stringValue(question.topic),
      'prompt': _stringValue(question.prompt),
      'answers': _arrayValue(question.answers),
      'correctIndex': _integerValue(question.correctIndex),
      'explanation': _stringValue(question.explanation),
      'translations': {
        'mapValue': {'fields': translations},
      },
      'updatedAt': {'timestampValue': DateTime.now().toUtc().toIso8601String()},
    };
  }

  Map<String, dynamic> _arrayValue(List<String> values) => {
    'arrayValue': {'values': values.map(_stringValue).toList()},
  };

  Map<String, dynamic> _documentFields(Map<String, dynamic> document) {
    final fields = document['fields'];
    return fields is Map ? Map<String, dynamic>.from(fields) : {};
  }

  String _readString(Map<String, dynamic> fields, String name) {
    final value = fields[name];
    return value is Map ? (value['stringValue'] as String? ?? '') : '';
  }

  int _readInt(Map<String, dynamic> fields, String name) {
    final value = fields[name];
    if (value is! Map) return 0;
    return int.tryParse(value['integerValue']?.toString() ?? '') ?? 0;
  }

  Map<String, dynamic> _stringValue(String value) => {'stringValue': value};

  Map<String, dynamic> _integerValue(int value) => {
    'integerValue': value.toString(),
  };

  Uri _authUri(String endpoint) => Uri.https(
    'identitytoolkit.googleapis.com',
    '/v1/$endpoint',
    {'key': _apiKey},
  );

  Uri _firestoreUri(String path, [Map<String, String> query = const {}]) =>
      Uri.https(
        'firestore.googleapis.com',
        '/v1/projects/$_projectId/databases/(default)/documents/$path',
        {'key': _apiKey, ...query},
      );

  Future<Map<String, dynamic>> _request(
    Uri uri, {
    String method = 'GET',
    Map<String, dynamic>? body,
    bool authenticated = false,
    bool retryWithRefreshToken = true,
  }) async {
    if (authenticated && _idToken == null) {
      throw const FirebaseBackendException('Sign in before syncing data.');
    }
    try {
      final request = await _httpClient.openUrl(method, uri);
      request.headers.contentType = ContentType.json;
      if (authenticated) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $_idToken',
        );
      }
      if (body != null) request.write(jsonEncode(body));
      final response = await request.close();
      final text = await utf8.decoder.bind(response).join();
      final data = text.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(text) as Map);
      if (response.statusCode == 401 &&
          authenticated &&
          retryWithRefreshToken &&
          _refreshToken != null) {
        await _refreshSession();
        return _request(
          uri,
          method: method,
          body: body,
          authenticated: true,
          retryWithRefreshToken: false,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = data['error'];
        final message = error is Map ? error['message']?.toString() : null;
        throw FirebaseBackendException(
          _friendlyError(message ?? 'Firebase request failed.'),
        );
      }
      return data;
    } on SocketException catch (error) {
      throw FirebaseBackendException(
        'Could not reach Firebase: ${error.message}',
      );
    }
  }

  Future<void> _refreshSession() async {
    final request = await _httpClient.postUrl(
      Uri.https('securetoken.googleapis.com', '/v1/token', {'key': _apiKey}),
    );
    request.headers.contentType = ContentType(
      'application',
      'x-www-form-urlencoded',
    );
    request.write(
      'grant_type=refresh_token&refresh_token='
      '${Uri.encodeQueryComponent(_refreshToken!)}',
    );
    final response = await request.close();
    final text = await utf8.decoder.bind(response).join();
    final data = text.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(text) as Map);
    final token = data['id_token'] as String?;
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        token == null) {
      final error = data['error'];
      final message = error is Map ? error['message']?.toString() : null;
      throw FirebaseBackendException(
        _friendlyError(message ?? 'Firebase session expired. Sign in again.'),
      );
    }
    _idToken = token;
    _refreshToken = data['refresh_token'] as String? ?? _refreshToken;
  }

  void _setSession(Map<String, dynamic> response, {String displayName = ''}) {
    final id = response['localId'] as String?;
    final token = response['idToken'] as String?;
    if (id == null || token == null) {
      throw const FirebaseBackendException(
        'Firebase returned an incomplete sign-in response.',
      );
    }
    _idToken = token;
    _refreshToken = response['refreshToken'] as String? ?? _refreshToken;
    _user = FirebaseUser(
      id: id,
      email: response['email'] as String? ?? '',
      displayName:
          response['displayName'] as String? ??
          (displayName.isNotEmpty
              ? displayName
              : (response['email'] as String? ?? '').split('@').first),
    );
  }

  String _friendlyError(String message) => switch (message) {
    'EMAIL_EXISTS' => 'An account already uses this email.',
    'INVALID_LOGIN_CREDENTIALS' ||
    'EMAIL_NOT_FOUND' ||
    'INVALID_PASSWORD' => 'Email or password is incorrect.',
    'WEAK_PASSWORD' => 'Use a password with at least 6 characters.',
    'OPERATION_NOT_ALLOWED' =>
      'Enable Email/Password sign-in in Firebase Authentication.',
    'PERMISSION_DENIED' =>
      'Firestore rules denied this action. Check the user role and rules.',
    _ => message.replaceAll('_', ' ').toLowerCase(),
  };

  void _requireConfiguration() {
    if (!isConfigured) {
      throw const FirebaseBackendException(
        'Set FIREBASE_API_KEY and FIREBASE_PROJECT_ID to connect Firebase.',
      );
    }
  }

  void _requireSignedIn() {
    _requireConfiguration();
    if (!isSignedIn) {
      throw const FirebaseBackendException('Sign in to sync your data.');
    }
  }

  @override
  void dispose() {
    _httpClient.close(force: true);
    super.dispose();
  }
}

class FirebaseUser {
  const FirebaseUser({
    required this.id,
    required this.email,
    required this.displayName,
  });

  final String id;
  final String email;
  final String displayName;
}

class FirebaseBackendException implements Exception {
  const FirebaseBackendException(this.message);

  final String message;

  @override
  String toString() => message;
}
