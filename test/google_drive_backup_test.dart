import 'package:flutter_test/flutter_test.dart';
import 'package:kankor_pro/models.dart';
import 'package:kankor_pro/services/google_drive_backup.dart';

void main() {
  test('backup payload contains question data and a stable export time', () {
    final payload = GoogleDriveBackupService.createBackupPayload({
      'Math': [
        const QuizQuestion(
          id: 'q1',
          topic: 'Algebra',
          prompt: 'What is 2 + 2?',
          answers: ['3', '4', '5', '6'],
          correctIndex: 1,
          explanation: 'Add the two numbers.',
          translations: {
            'fa': QuestionTranslation(
              topic: 'جبر',
              prompt: 'حاصل ۲ + ۲ چیست؟',
              answers: ['۳', '۴', '۵', '۶'],
              explanation: '۲ + ۲ برابر با ۴ است.',
            ),
          },
        ),
      ],
    }, exportedAt: DateTime.utc(2026, 12, 16));

    expect(payload['formatVersion'], 1);
    expect(payload['exportedAt'], '2026-12-16T00:00:00.000Z');
    expect(payload['questions'], [
      {
        'subject': 'Math',
        'id': 'q1',
        'topic': 'Algebra',
        'prompt': 'What is 2 + 2?',
        'answers': ['3', '4', '5', '6'],
        'correctIndex': 1,
        'explanation': 'Add the two numbers.',
        'translations': {
          'fa': {
            'topic': 'جبر',
            'prompt': 'حاصل ۲ + ۲ چیست؟',
            'answers': ['۳', '۴', '۵', '۶'],
            'explanation': '۲ + ۲ برابر با ۴ است.',
          },
        },
      },
    ]);
  });

  test('localized questions use translations and fall back to English', () {
    const question = QuizQuestion(
      topic: 'Algebra',
      prompt: 'What is 2 + 2?',
      answers: ['3', '4', '5', '6'],
      correctIndex: 1,
      explanation: 'Add the two numbers.',
      translations: {
        'ps': QuestionTranslation(
          topic: 'الجبر',
          prompt: '۲ + ۲ څو کېږي؟',
          answers: ['۳', '۴', '۵', '۶'],
          explanation: '۲ او ۲ جمع کړئ.',
        ),
      },
    );

    expect(question.localized('ps').prompt, '۲ + ۲ څو کېږي؟');
    expect(question.localized('ps').correctIndex, 1);
    expect(question.localized('fa').prompt, question.prompt);
  });

  test('incomplete translation falls back to the base question', () {
    const question = QuizQuestion(
      topic: 'Algebra',
      prompt: 'What is 2 + 2?',
      answers: ['3', '4', '5', '6'],
      correctIndex: 1,
      explanation: 'Add the two numbers.',
      translations: {
        'fa': QuestionTranslation(
          topic: 'جبر',
          prompt: 'حاصل ۲ + ۲ چیست؟',
          answers: ['۳', '۴'],
          explanation: '۲ + ۲ برابر با ۴ است.',
        ),
      },
    );

    expect(question.localized('fa').prompt, question.prompt);
  });
}
