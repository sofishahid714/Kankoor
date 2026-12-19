import 'package:flutter/material.dart';

class StudySubject {
  const StudySubject({
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String name;
  final String description;
  final IconData icon;
  final Color color;
}

class QuizQuestion {
  const QuizQuestion({
    this.id,
    required this.topic,
    required this.prompt,
    required this.answers,
    required this.correctIndex,
    required this.explanation,
    this.translations = const {},
  });

  final String? id;
  final String topic;
  final String prompt;
  final List<String> answers;
  final int correctIndex;
  final String explanation;
  final Map<String, QuestionTranslation> translations;

  QuizQuestion copyWith({
    String? id,
    String? topic,
    String? prompt,
    List<String>? answers,
    int? correctIndex,
    String? explanation,
    Map<String, QuestionTranslation>? translations,
  }) => QuizQuestion(
    id: id ?? this.id,
    topic: topic ?? this.topic,
    prompt: prompt ?? this.prompt,
    answers: answers ?? this.answers,
    correctIndex: correctIndex ?? this.correctIndex,
    explanation: explanation ?? this.explanation,
    translations: translations ?? this.translations,
  );

  QuizQuestion localized(String language) {
    final translation = translations[language];
    if (translation == null ||
        translation.topic.trim().isEmpty ||
        translation.prompt.trim().isEmpty ||
        translation.answers.length != 4 ||
        translation.answers.any((answer) => answer.trim().isEmpty) ||
        translation.explanation.trim().isEmpty) {
      return this;
    }
    return copyWith(
      topic: translation.topic,
      prompt: translation.prompt,
      answers: translation.answers,
      explanation: translation.explanation,
    );
  }
}

class QuestionTranslation {
  const QuestionTranslation({
    required this.topic,
    required this.prompt,
    required this.answers,
    required this.explanation,
  });

  final String topic;
  final String prompt;
  final List<String> answers;
  final String explanation;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.userId,
    required this.displayName,
    required this.xp,
    required this.quizzes,
  });

  final String userId;
  final String displayName;
  final int xp;
  final int quizzes;
}
