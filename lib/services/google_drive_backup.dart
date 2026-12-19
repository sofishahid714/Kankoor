import 'dart:convert';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';

import '../models.dart';

class GoogleDriveBackupService {
  GoogleDriveBackupService({
    HttpClient? httpClient,
    GoogleSignIn? googleSignIn,
    String serverClientId = _defaultServerClientId,
  }) : _httpClient = httpClient ?? HttpClient(),
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
       _serverClientId = serverClientId;

  static const _defaultServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const _driveAppDataScope =
      'https://www.googleapis.com/auth/drive.appdata';
  static const _backupFileName = 'kankor-pro-backup.json';
  static const _boundary = 'kankor-pro-drive-backup-boundary';

  final HttpClient _httpClient;
  final GoogleSignIn _googleSignIn;
  final String _serverClientId;
  bool _initialized = false;

  static Map<String, Object> createBackupPayload(
    Map<String, List<QuizQuestion>> questions, {
    DateTime? exportedAt,
  }) => {
    'formatVersion': 1,
    'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'questions': [
      for (final subject in questions.keys.toList()..sort())
        for (final question in questions[subject]!)
          {
            'subject': subject,
            'id': question.id,
            'topic': question.topic,
            'prompt': question.prompt,
            'answers': question.answers,
            'correctIndex': question.correctIndex,
            'explanation': question.explanation,
            'translations': {
              for (final entry in question.translations.entries)
                entry.key: {
                  'topic': entry.value.topic,
                  'prompt': entry.value.prompt,
                  'answers': entry.value.answers,
                  'explanation': entry.value.explanation,
                },
            },
          },
    ],
  };

  Future<void> backupQuestions(
    Map<String, List<QuizQuestion>> questions,
  ) async {
    if (_serverClientId.isEmpty) {
      throw const DriveBackupException(
        'Set GOOGLE_SERVER_CLIENT_ID to enable Google Drive backups.',
      );
    }

    try {
      if (!_initialized) {
        await _googleSignIn.initialize(serverClientId: _serverClientId);
        _initialized = true;
      }

      final account = await _googleSignIn.authenticate(
        scopeHint: const [_driveAppDataScope],
      );
      final authorization =
          await account.authorizationClient.authorizationForScopes(const [
            _driveAppDataScope,
          ]) ??
          await account.authorizationClient.authorizeScopes(const [
            _driveAppDataScope,
          ]);

      final payload = jsonEncode(createBackupPayload(questions));
      final existingFileId = await _findExistingBackup(
        authorization.accessToken,
      );
      await _uploadBackup(
        authorization.accessToken,
        payload,
        existingFileId: existingFileId,
      );
    } on DriveBackupException {
      rethrow;
    } on Exception catch (error) {
      throw DriveBackupException('Google Drive backup failed: $error');
    }
  }

  Future<String?> _findExistingBackup(String accessToken) async {
    final response = await _request(
      Uri.https('www.googleapis.com', '/drive/v3/files', {
        'q': "name = '$_backupFileName' and trashed = false",
        'spaces': 'appDataFolder',
        'pageSize': '1',
        'fields': 'files(id)',
      }),
      accessToken,
    );
    final files = response['files'];
    if (files is! List || files.isEmpty || files.first is! Map) return null;
    return (files.first as Map)['id'] as String?;
  }

  Future<void> _uploadBackup(
    String accessToken,
    String payload, {
    required String? existingFileId,
  }) async {
    final isUpdate = existingFileId != null;
    final uri = Uri.https(
      'www.googleapis.com',
      isUpdate
          ? '/upload/drive/v3/files/$existingFileId'
          : '/upload/drive/v3/files',
      {'uploadType': isUpdate ? 'media' : 'multipart', 'fields': 'id'},
    );
    final request = await _httpClient.openUrl(isUpdate ? 'PATCH' : 'POST', uri);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
    if (isUpdate) {
      request.headers.contentType = ContentType.json;
      request.write(payload);
    } else {
      request.headers.contentType = ContentType(
        'multipart',
        'related',
        parameters: {'boundary': _boundary},
      );
      request.write('--$_boundary\r\n');
      request.write('Content-Type: application/json; charset=UTF-8\r\n\r\n');
      request.write(
        jsonEncode({
          'name': _backupFileName,
          'mimeType': 'application/json',
          'parents': ['appDataFolder'],
        }),
      );
      request.write('\r\n');
      request.write('--$_boundary\r\n');
      request.write('Content-Type: application/json; charset=UTF-8\r\n\r\n');
      request.write(payload);
      request.write('\r\n--$_boundary--');
    }

    final response = await request.close();
    final text = await utf8.decoder.bind(response).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DriveBackupException(_driveErrorMessage(text, response.statusCode));
    }
  }

  Future<Map<String, dynamic>> _request(Uri uri, String accessToken) async {
    final request = await _httpClient.getUrl(uri);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
    final response = await request.close();
    final text = await utf8.decoder.bind(response).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DriveBackupException(_driveErrorMessage(text, response.statusCode));
    }
    return Map<String, dynamic>.from(jsonDecode(text) as Map);
  }

  String _driveErrorMessage(String text, int statusCode) {
    if (statusCode == 401) {
      return 'Google Drive authorization expired. Try the backup again.';
    }
    try {
      final data = jsonDecode(text) as Map;
      final error = data['error'];
      final message = error is Map ? error['message'] : null;
      if (message is String && message.isNotEmpty) return message;
    } on FormatException {
      // Use the status code when Drive does not return a JSON error.
    }
    return 'Google Drive returned HTTP $statusCode.';
  }

  void dispose() {
    _httpClient.close(force: true);
  }
}

class DriveBackupException implements Exception {
  const DriveBackupException(this.message);

  final String message;

  @override
  String toString() => message;
}
