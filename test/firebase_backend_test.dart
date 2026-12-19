import 'package:flutter_test/flutter_test.dart';
import 'package:kankor_pro/services/firebase_backend.dart';

void main() {
  test('unconfigured Firebase reports setup instructions before networking',
      () async {
    final backend = FirebaseBackend(apiKey: '', projectId: '');
    addTearDown(backend.dispose);

    expect(backend.isConfigured, isFalse);
    await expectLater(
      backend.signIn(email: 'student@example.com', password: 'password123'),
      throwsA(
        isA<FirebaseBackendException>().having(
          (error) => error.message,
          'message',
          contains('FIREBASE_API_KEY'),
        ),
      ),
    );
  });
}
