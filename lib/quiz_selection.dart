import 'dart:math';

import 'models.dart';

Map<String, List<QuizQuestion>> selectFreePracticeQuestions(
  Map<String, List<QuizQuestion>> questions, {
  required Random random,
}) {
  return {
    for (final entry in questions.entries)
      if (entry.value.isNotEmpty)
        entry.key: (List<QuizQuestion>.of(
          entry.value,
        )..shuffle(random)).take(3 + random.nextInt(3)).toList(),
  };
}
