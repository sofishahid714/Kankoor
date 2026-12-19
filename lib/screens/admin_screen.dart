import 'package:flutter/material.dart';

import '../models.dart';
import '../sample_data.dart';
import '../services/firebase_backend.dart';
import '../theme.dart';
import '../widgets/ui_helpers.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({
    required this.questionsBySubject,
    required this.backend,
    required this.onQuestionsChanged,
    super.key,
  });

  final Map<String, List<QuizQuestion>> questionsBySubject;
  final FirebaseBackend backend;
  final void Function(String subject, List<QuizQuestion> questions)
  onQuestionsChanged;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String _selectedSubject = studySubjects.first.name;
  bool _loading = false;

  List<QuizQuestion> get _questions =>
      widget.questionsBySubject[_selectedSubject] ?? const [];

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    if (!widget.backend.isConfigured) return;
    final subject = _selectedSubject;
    setState(() => _loading = true);
    try {
      final questions = await widget.backend.listQuestions(subject);
      if (mounted && subject == _selectedSubject) {
        widget.onQuestionsChanged(subject, questions);
      }
    } on FirebaseBackendException catch (error) {
      if (mounted && subject == _selectedSubject) {
        widget.onQuestionsChanged(subject, const []);
        _showMessage(error.message);
      }
    } finally {
      if (mounted && subject == _selectedSubject) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _editQuestion({QuizQuestion? question, int? index}) async {
    final result = await showDialog<QuizQuestion>(
      context: context,
      builder: (_) => _QuestionEditor(question: question),
    );
    if (result == null || !mounted) return;

    var saved = result;
    if (widget.backend.isConfigured) {
      try {
        saved = await widget.backend.saveQuestion(_selectedSubject, result);
      } on FirebaseBackendException catch (error) {
        _showMessage(error.message);
        return;
      }
    }
    if (!mounted) return;
    final updated = List<QuizQuestion>.of(_questions);
    if (index == null) {
      updated.insert(0, saved);
    } else {
      updated[index] = saved;
    }
    widget.onQuestionsChanged(_selectedSubject, updated);
  }

  Future<void> _deleteQuestion(int index) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete question?'),
        content: Text(
          widget.backend.isConfigured
              ? 'This permanently removes the question from Firebase.'
              : 'This removes the question from this local preview.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF376A),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    final question = _questions[index];
    if (widget.backend.isConfigured) {
      if (question.id == null) {
        _showMessage('This question is missing its Firebase document ID.');
        return;
      }
      try {
        await widget.backend.deleteQuestion(question.id!);
      } on FirebaseBackendException catch (error) {
        _showMessage(error.message);
        return;
      }
    }
    if (!mounted) return;
    final updated = List<QuizQuestion>.of(_questions)..removeAt(index);
    widget.onQuestionsChanged(_selectedSubject, updated);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
      children: [
        const Eyebrow('Admin', color: violet),
        const SizedBox(height: 5),
        Text(
          'Question manager',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 23),
        Row(
          children: [
            const Expanded(child: Eyebrow('Subjects')),
            TextButton.icon(
              onPressed: () => _showAddSubject(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 53,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: studySubjects.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final subject = studySubjects[index];
              final selected = subject.name == _selectedSubject;
              return ChoiceChip(
                selected: selected,
                onSelected: (_) {
                  setState(() => _selectedSubject = subject.name);
                  _loadQuestions();
                },
                avatar: Icon(
                  subject.icon,
                  color: selected ? Colors.white : subject.color,
                  size: 17,
                ),
                label: Text(subject.name),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : muted,
                  fontWeight: FontWeight.w800,
                ),
                backgroundColor: panel,
                selectedColor: const Color(0xFF392858),
                side: BorderSide(
                  color: selected ? violet : const Color(0xFF393746),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 22),
        if (_loading) const LinearProgressIndicator(color: violet),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedSubject,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '${_questions.length} questions, newest first',
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => _editQuestion(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
              style: FilledButton.styleFrom(
                backgroundColor: violet,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        if (_questions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  const Icon(
                    Icons.library_books_outlined,
                    size: 34,
                    color: muted,
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'No questions yet',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Add a question to get started.',
                    style: TextStyle(color: muted),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _editQuestion(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add question'),
                  ),
                ],
              ),
            ),
          )
        else
          ...List.generate(_questions.length, (index) {
            final question = _questions[index];
            return _QuestionCard(
              question: question,
              onEdit: () => _editQuestion(question: question, index: index),
              onDelete: () => _deleteQuestion(index),
            );
          }),
        const SizedBox(height: 10),
        Text(
          widget.backend.isConfigured
              ? 'Questions sync with Firebase. Admin write access is controlled by Firestore rules.'
              : 'Demo questions are temporary and reset when the app restarts.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 11),
        ),
      ],
    );
  }

  Future<void> _showAddSubject(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Subjects'),
        content: const Text(
          'The subject list is sample data for now. Add and edit subjects when the backend is connected.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.onEdit,
    required this.onDelete,
  });

  final QuizQuestion question;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 13, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: violet.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    question.topic,
                    style: const TextStyle(
                      color: Color(0xFFD8C6FF),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit question',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Delete question',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Text(
              question.prompt,
              style: const TextStyle(fontWeight: FontWeight.w800, height: 1.4),
            ),
            const SizedBox(height: 9),
            for (var index = 0; index < question.answers.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${String.fromCharCode(65 + index)}. ${question.answers[index]}',
                  style: TextStyle(
                    color: index == question.correctIndex
                        ? const Color(0xFF19C995)
                        : muted,
                    fontSize: 13,
                    fontWeight: index == question.correctIndex
                        ? FontWeight.w800
                        : FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({this.question});

  final QuizQuestion? question;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  static const _languages = {
    'en': 'English',
    'fa': 'Persian',
    'ps': 'Pashto',
    'prs': 'Dari',
  };

  late final Map<String, _QuestionLanguageDraft> _drafts;
  String _selectedLanguage = 'en';
  int _correctIndex = 0;
  final _formKey = GlobalKey<FormState>();

  _QuestionLanguageDraft get _draft => _drafts[_selectedLanguage]!;

  @override
  void initState() {
    super.initState();
    final question = widget.question;
    _drafts = {
      for (final language in _languages.keys)
        language: _QuestionLanguageDraft(
          translation: language == 'en'
              ? QuestionTranslation(
                  topic: question?.topic ?? '',
                  prompt: question?.prompt ?? '',
                  answers: question?.answers ?? const [],
                  explanation: question?.explanation ?? '',
                )
              : question?.translations[language],
        ),
    };
    _correctIndex = question?.correctIndex ?? 0;
  }

  @override
  void dispose() {
    for (final draft in _drafts.values) {
      draft.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final english = _drafts['en']!;
    if (!english.isComplete) {
      setState(() => _selectedLanguage = 'en');
      _formKey.currentState!.validate();
      return;
    }
    final incompleteTranslation = _drafts.entries
        .where((entry) => entry.key != 'en' && entry.value.hasContent)
        .where((entry) => !entry.value.isComplete)
        .firstOrNull;
    if (incompleteTranslation != null) {
      setState(() => _selectedLanguage = incompleteTranslation.key);
      _formKey.currentState!.validate();
      return;
    }
    final translations = <String, QuestionTranslation>{
      for (final entry in _drafts.entries)
        if (entry.key != 'en' && entry.value.hasContent)
          entry.key: entry.value.toTranslation(),
    };
    Navigator.of(context).pop(
      QuizQuestion(
        id: widget.question?.id,
        topic: english.topic.text.trim(),
        prompt: english.prompt.text.trim(),
        answers: english.answers
            .map((controller) => controller.text.trim())
            .toList(),
        correctIndex: _correctIndex,
        explanation: english.explanation.text.trim(),
        translations: translations,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rtl = _selectedLanguage != 'en';
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: AlertDialog(
        title: Text(widget.question == null ? 'Add question' : 'Edit question'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _selectedLanguage,
                    decoration: const InputDecoration(labelText: 'Language'),
                    items: [
                      for (final entry in _languages.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedLanguage = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _draft.topic,
                    decoration: const InputDecoration(labelText: 'Topic'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _draft.prompt,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Question'),
                    validator: _required,
                  ),
                  const SizedBox(height: 15),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Answers · select the correct one',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  RadioGroup<int>(
                    groupValue: _correctIndex,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _correctIndex = value);
                      }
                    },
                    child: Column(
                      children: [
                        for (var index = 0; index < 4; index++)
                          Row(
                            children: [
                              Radio<int>(
                                value: index,
                                activeColor: const Color(0xFF19C995),
                              ),
                              Expanded(
                                child: TextFormField(
                                  controller: _draft.answers[index],
                                  decoration: InputDecoration(
                                    labelText:
                                        'Answer ${String.fromCharCode(65 + index)}',
                                  ),
                                  validator: _required,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _draft.explanation,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Explanation'),
                    validator: _required,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(backgroundColor: violet),
            child: const Text('Save question'),
          ),
        ],
      ),
    );
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;
}

class _QuestionLanguageDraft {
  _QuestionLanguageDraft({QuestionTranslation? translation})
    : topic = TextEditingController(text: translation?.topic ?? ''),
      prompt = TextEditingController(text: translation?.prompt ?? ''),
      answers = List.generate(
        4,
        (index) => TextEditingController(
          text: translation != null && index < translation.answers.length
              ? translation.answers[index]
              : '',
        ),
      ),
      explanation = TextEditingController(text: translation?.explanation ?? '');

  final TextEditingController topic;
  final TextEditingController prompt;
  final List<TextEditingController> answers;
  final TextEditingController explanation;

  bool get hasContent =>
      topic.text.trim().isNotEmpty ||
      prompt.text.trim().isNotEmpty ||
      answers.any((answer) => answer.text.trim().isNotEmpty) ||
      explanation.text.trim().isNotEmpty;

  bool get isComplete =>
      topic.text.trim().isNotEmpty &&
      prompt.text.trim().isNotEmpty &&
      answers.every((answer) => answer.text.trim().isNotEmpty) &&
      explanation.text.trim().isNotEmpty;

  QuestionTranslation toTranslation() => QuestionTranslation(
    topic: topic.text.trim(),
    prompt: prompt.text.trim(),
    answers: answers.map((answer) => answer.text.trim()).toList(),
    explanation: explanation.text.trim(),
  );

  void dispose() {
    topic.dispose();
    prompt.dispose();
    for (final answer in answers) {
      answer.dispose();
    }
    explanation.dispose();
  }
}
