import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/ui_helpers.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    required this.subject,
    required this.questions,
    required this.onCompleted,
    this.language = 'en',
    super.key,
  });

  final StudySubject subject;
  final List<QuizQuestion> questions;
  final Future<void> Function(int correct, int total) onCompleted;
  final String language;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _questionIndex = 0;
  int _selectedAnswer = -1;
  int _correctAnswers = 0;
  int _hearts = 5;
  bool _finished = false;

  QuizQuestion get _question => widget.questions[_questionIndex];

  void _selectAnswer(int index) {
    if (_selectedAnswer != -1) return;
    setState(() {
      _selectedAnswer = index;
      if (index == _question.correctIndex) {
        _correctAnswers++;
      } else {
        _hearts--;
      }
    });
  }

  Future<void> _nextQuestion() async {
    if (_questionIndex + 1 == widget.questions.length || _hearts == 0) {
      setState(() => _finished = true);
      try {
        await widget.onCompleted(_correctAnswers, _questionIndex + 1);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Score was not saved: $error')),
          );
        }
      }
      return;
    }
    setState(() {
      _questionIndex++;
      _selectedAnswer = -1;
    });
  }

  void _restart() {
    setState(() {
      _questionIndex = 0;
      _selectedAnswer = -1;
      _correctAnswers = 0;
      _hearts = 5;
      _finished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Close quiz',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
          ),
          title: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: _finished
                  ? 1
                  : (_questionIndex + 1) / widget.questions.length,
              minHeight: 9,
              backgroundColor: panelRaised,
              color: violet,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Row(
                children: [
                  const Icon(
                    Icons.favorite_rounded,
                    color: Color(0xFFFF376A),
                    size: 19,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$_hearts',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: _finished ? _buildResults(context) : _buildQuestion(context),
        ),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(
                'Question ${_questionIndex + 1}/${widget.questions.length} · ${_question.topic}',
                color: widget.subject.color,
              ),
              const SizedBox(height: 13),
              Text(
                _question.prompt,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 25),
              for (var index = 0; index < _question.answers.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: _AnswerTile(
                    index: index,
                    text: _question.answers[index],
                    selectedIndex: _selectedAnswer,
                    correctIndex: _question.correctIndex,
                    onTap: () => _selectAnswer(index),
                  ),
                ),
              if (_selectedAnswer != -1) ...[
                const SizedBox(height: 7),
                _AnswerFeedback(
                  correct: _selectedAnswer == _question.correctIndex,
                  correctAnswer: _question.answers[_question.correctIndex],
                  explanation: _question.explanation,
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label:
                        _questionIndex + 1 == widget.questions.length ||
                            _hearts == 0
                        ? 'See results'
                        : 'Continue',
                    onPressed: _nextQuestion,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    final total = _questionIndex + 1;
    final percent = (_correctAnswers / total * 100).round();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: violet.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                size: 48,
                color: violet,
              ),
            ),
            const SizedBox(height: 24),
            const Eyebrow('Round complete', color: violet),
            const SizedBox(height: 8),
            Text(
              '$percent% score',
              style: Theme.of(
                context,
              ).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 9),
            Text(
              'You got $_correctAnswers out of $total questions right.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 15),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: MetricCard(
                    icon: Icons.check_circle_rounded,
                    value: '$_correctAnswers',
                    label: 'Correct',
                    color: const Color(0xFF19C995),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricCard(
                    icon: Icons.favorite_rounded,
                    value: '$_hearts',
                    label: 'Hearts left',
                    color: const Color(0xFFFF376A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: 'Try again',
                icon: Icons.refresh_rounded,
                onPressed: _restart,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to subjects'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.index,
    required this.text,
    required this.selectedIndex,
    required this.correctIndex,
    required this.onTap,
  });

  final int index;
  final String text;
  final int selectedIndex;
  final int correctIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final answered = selectedIndex != -1;
    final selected = selectedIndex == index;
    final isCorrect = index == correctIndex;
    final color = !answered
        ? const Color(0xFF393746)
        : isCorrect
        ? const Color(0xFF17C995)
        : selected
        ? const Color(0xFFFF376A)
        : const Color(0xFF393746);
    final background = !answered
        ? panel
        : isCorrect
        ? const Color(0xFF15362F)
        : selected
        ? const Color(0xFF3B202C)
        : panel;
    final letter = String.fromCharCode(65 + index);

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: answered ? null : onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          constraints: const BoxConstraints(minHeight: 66),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: color, width: answered ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 31,
                height: 31,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 1.5),
                ),
                child: answered
                    ? Icon(
                        isCorrect
                            ? Icons.check_rounded
                            : selected
                            ? Icons.close_rounded
                            : Icons.circle,
                        size: 17,
                        color: color,
                      )
                    : Text(
                        letter,
                        style: const TextStyle(
                          color: muted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: answered && (selected || isCorrect)
                        ? color
                        : Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerFeedback extends StatelessWidget {
  const _AnswerFeedback({
    required this.correct,
    required this.correctAnswer,
    required this.explanation,
  });

  final bool correct;
  final String correctAnswer;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final color = correct ? const Color(0xFF19C995) : const Color(0xFFFF376A);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  correct ? 'Correct!' : 'Correct answer: $correctAnswer',
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            explanation,
            style: const TextStyle(
              color: muted,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
