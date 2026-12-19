import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';
import '../quiz_selection.dart';
import '../sample_data.dart';
import '../services/firebase_backend.dart';
import '../theme.dart';
import '../widgets/ui_helpers.dart';
import 'quiz_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.questions,
    required this.backend,
    required this.onOpenAdmin,
    required this.isPro,
    super.key,
  });

  final Map<String, List<QuizQuestion>> questions;
  final FirebaseBackend backend;
  final VoidCallback onOpenAdmin;
  final bool isPro;

  static const _questionLanguages = {
    'en': 'English',
    'fa': 'Persian',
    'ps': 'Pashto',
    'prs': 'Dari',
  };

  Future<void> _openQuiz(BuildContext context, StudySubject subject) async {
    final language = await _chooseLanguage(context);
    if (language == null || !context.mounted) return;

    List<QuizQuestion> subjectQuestions;
    if (backend.isConfigured) {
      try {
        subjectQuestions = await backend.listQuestions(subject.name);
      } on FirebaseBackendException catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.message)));
        }
        return;
      }
    } else {
      subjectQuestions = questions[subject.name] ?? const <QuizQuestion>[];
    }
    subjectQuestions = subjectQuestions
        .map((question) => question.localized(language))
        .toList();
    if (!context.mounted) return;
    if (subjectQuestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No questions added for ${subject.name} yet.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          subject: subject,
          questions: subjectQuestions,
          language: language,
          onCompleted: (correct, total) async {
            if (!backend.isConfigured) return;
            if (!backend.isSignedIn) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sign in from Profile to save your score.'),
                ),
              );
              return;
            }
            await backend.saveQuizResult(
              subject: subject.name,
              correct: correct,
              total: total,
            );
          },
        ),
      ),
    );
  }

  Future<void> _openFreePractice(BuildContext context) async {
    final language = await _chooseLanguage(context);
    if (language == null || !context.mounted) return;

    final questionsBySubject = <String, List<QuizQuestion>>{};
    if (backend.isConfigured) {
      try {
        for (final subject in studySubjects) {
          questionsBySubject[subject.name] = await backend.listQuestions(
            subject.name,
          );
        }
      } on FirebaseBackendException catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.message)));
        }
        return;
      }
    } else {
      questionsBySubject.addAll(questions);
    }

    final random = Random();
    final selected = selectFreePracticeQuestions(
      questionsBySubject,
      random: random,
    );
    final selectedQuestions =
        selected.values
            .expand((subjectQuestions) => subjectQuestions)
            .map((question) => question.localized(language))
            .toList()
          ..shuffle(random);
    if (!context.mounted) return;
    if (selectedQuestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No questions are available yet.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          subject: studySubjects.first,
          questions: selectedQuestions,
          language: language,
          onCompleted: (correct, total) async {
            if (!backend.isConfigured) return;
            if (!backend.isSignedIn) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sign in from Profile to save your score.'),
                ),
              );
              return;
            }
            await backend.saveQuizResult(
              subject: 'Mixed practice',
              correct: correct,
              total: total,
            );
          },
        ),
      ),
    );
  }

  Future<String?> _chooseLanguage(BuildContext context) {
    var selectedLanguage = 'prs';
    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Choose question language'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioGroup<String>(
                groupValue: selectedLanguage,
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => selectedLanguage = value);
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final entry in _questionLanguages.entries)
                      RadioListTile<String>(
                        value: entry.key,
                        title: Text(entry.value),
                        contentPadding: EdgeInsets.zero,
                      ),
                  ],
                ),
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Missing translations use English.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selectedLanguage),
              child: const Text('Start quiz'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 760
        ? 3
        : width >= 520
        ? 2
        : 1;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: violet.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: violet,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Text.rich(
                    TextSpan(
                      text: 'Kankor ',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                      children: [
                        if (isPro)
                          const TextSpan(
                            text: 'Pro',
                            style: TextStyle(color: violet),
                          ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (isPro)
                    IconButton(
                      tooltip: 'Admin question manager',
                      onPressed: onOpenAdmin,
                      icon: const Icon(Icons.tune_rounded, color: muted),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              _WelcomeCard(
                isPro: isPro,
                onStart: () => isPro
                    ? _openQuiz(context, studySubjects[0])
                    : _openFreePractice(context),
              ),
              if (isPro) ...[
                const SizedBox(height: 28),
                const Eyebrow('Choose a subject'),
                const SizedBox(height: 14),
              ],
              if (isPro)
                ...List.generate((studySubjects.length / columns).ceil(), (
                  row,
                ) {
                  final start = row * columns;
                  final end = (start + columns)
                      .clamp(0, studySubjects.length)
                      .toInt();
                  final subjects = studySubjects.sublist(start, end);
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: row == (studySubjects.length / columns).ceil() - 1
                          ? 0
                          : 12,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var index = 0; index < columns; index++) ...[
                          if (index > 0) const SizedBox(width: 12),
                          Expanded(
                            child: index < subjects.length
                                ? _SubjectCard(
                                    subject: subjects[index],
                                    onTap: () =>
                                        _openQuiz(context, subjects[index]),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: Color(0xFFFF8A28),
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'A little practice every day adds up.',
                          style: TextStyle(
                            color: muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => isPro
                            ? _openQuiz(context, studySubjects[0])
                            : _openFreePractice(context),
                        child: const Text('Practice'),
                      ),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.onStart, required this.isPro});

  final VoidCallback onStart;
  final bool isPro;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7040DA), Color(0xFF9A6BFF)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(
            color: Color(0x554F27A0),
            offset: Offset(0, 7),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow(
            'Kankor entrance exam practice',
            color: Color(0xFFE2D3FF),
          ),
          const SizedBox(height: 12),
          Text(
            'Get ready for Kankor,\none round at a time.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              height: 1.12,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 17),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FeaturePill(
                icon: Icons.quiz_outlined,
                text: isPro ? '5 questions' : '3–5 per subject',
              ),
              _FeaturePill(
                icon: Icons.favorite_rounded,
                text: '5 hearts to spare',
              ),
              _FeaturePill(
                icon: Icons.lightbulb_outline,
                text: 'Answer explanations',
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onStart,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF6035C8),
            ),
            child: Text(
              isPro ? 'Start practicing' : 'Random practice',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject, required this.onTap});

  final StudySubject subject;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: subject.color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(subject.icon, color: subject.color, size: 25),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subject.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
