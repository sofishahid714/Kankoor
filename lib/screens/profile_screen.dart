import 'package:flutter/material.dart';

import '../models.dart';
import '../sample_data.dart';
import '../services/firebase_backend.dart';
import '../services/google_drive_backup.dart';
import '../theme.dart';
import '../widgets/ui_helpers.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.backend,
    required this.questions,
    required this.driveBackup,
    super.key,
  });

  final FirebaseBackend backend;
  final Map<String, List<QuizQuestion>> questions;
  final GoogleDriveBackupService driveBackup;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _backingUp = false;

  Future<void> _showAuthDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AuthDialog(backend: widget.backend),
    );
  }

  Future<void> _backupQuestions() async {
    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Back up to Google Drive?'),
        content: const Text(
          'Kankor Pro will create or replace its question-bank backup in your '
          'private app data folder. It cannot browse your other Drive files. '
          'Google will ask you to approve this access before the first backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: violet),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (shouldContinue != true || !mounted) return;

    setState(() => _backingUp = true);
    try {
      final questions = <String, List<QuizQuestion>>{};
      if (widget.backend.isConfigured) {
        for (final subject in studySubjects) {
          questions[subject.name] =
              await widget.backend.listQuestions(subject.name);
        }
      } else {
        questions.addAll({
          for (final entry in widget.questions.entries)
            entry.key: List<QuizQuestion>.of(entry.value),
        });
      }
      await widget.driveBackup.backupQuestions(questions);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Question bank backed up to Drive.')),
        );
      }
    } on DriveBackupException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on FirebaseBackendException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _backingUp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.backend.currentUser;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Your profile',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings will be available later.')),
              ),
              icon: const Icon(Icons.settings_outlined, color: muted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF7451C8), Color(0xFF9A75E4)]),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x443C2370),
                  offset: Offset(0, 6),
                  blurRadius: 0),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white54, width: 3),
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                alignment: Alignment.center,
                child: const Text('S',
                    style:
                        TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.displayName ?? 'Sk Hussainkhil',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w900)),
                    SizedBox(height: 4),
                    Text('Joined October 2026 · Best streak 0 days',
                        style: TextStyle(fontSize: 12)),
                    SizedBox(height: 6),
                    Text('Finish a quiz today to start a streak.',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Card(
          child: widget.backend.isSignedIn
              ? ListTile(
                  leading: const Icon(Icons.verified_user_rounded,
                      color: Color(0xFF19C995)),
                  title: Text(user?.displayName ?? 'Signed in',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(user?.email ?? ''),
                  trailing: TextButton(
                    onPressed: widget.backend.signOut,
                    child: const Text('Sign out'),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: widget.backend.isConfigured
                      ? Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Save your progress',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w900)),
                                  SizedBox(height: 4),
                                  Text('Sign in to sync quizzes and scores.',
                                      style: TextStyle(
                                          color: muted, fontSize: 12)),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: _showAuthDialog,
                              child: const Text('Sign in'),
                            ),
                          ],
                        )
                      : const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Firebase is not connected',
                                style: TextStyle(fontWeight: FontWeight.w900)),
                            SizedBox(height: 4),
                            Text(
                                'Use FIREBASE_API_KEY and FIREBASE_PROJECT_ID to enable accounts and cloud sync.',
                                style: TextStyle(color: muted, fontSize: 12)),
                          ],
                        ),
                ),
        ),
        const SizedBox(height: 19),
        const Row(
          children: [
            Expanded(
                child: MetricCard(
                    icon: Icons.local_fire_department_rounded,
                    value: '0',
                    label: 'Day streak',
                    color: Color(0xFFFF792F))),
            SizedBox(width: 10),
            Expanded(
                child: MetricCard(
                    icon: Icons.bolt_rounded,
                    value: '0',
                    label: 'Total XP',
                    color: violet)),
          ],
        ),
        const Row(
          children: [
            Expanded(
                child: MetricCard(
                    icon: Icons.track_changes_rounded,
                    value: '—',
                    label: 'Accuracy',
                    color: Color(0xFF19C995))),
            SizedBox(width: 10),
            Expanded(
                child: MetricCard(
                    icon: Icons.emoji_events_rounded,
                    value: '0',
                    label: 'Quizzes',
                    color: Color(0xFFFFB423))),
          ],
        ),
        const SizedBox(height: 13),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Expanded(
                        child: Text('This week',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w900))),
                    Text('0 XP',
                        style: TextStyle(
                            color: muted, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 100,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (index) {
                      final heights = [20.0, 30.0, 16.0, 42.0, 24.0, 34.0, 19.0];
                      final labels = ['W', 'T', 'F', 'S', 'S', 'M', 'T'];
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              height: heights[index],
                              margin: const EdgeInsets.symmetric(horizontal: 5),
                              decoration: BoxDecoration(
                                color: index == 6
                                    ? violet
                                    : const Color(0xFF393746),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 9),
                            Text(labels[index],
                                style: TextStyle(
                                    color: index == 6 ? violet : muted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 5),
                const Divider(color: Color(0xFF393746)),
                const Text('Practice activity will appear here.',
                    style: TextStyle(color: muted, fontSize: 12)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.cloud_upload_outlined, color: violet),
            title: const Text(
              'Google Drive backup',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text(
              'Save the current question bank in your private Drive app data.',
            ),
            trailing: _backingUp
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right_rounded, color: muted),
            onTap: _backingUp ? null : _backupQuestions,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.flag_outlined, color: violet),
            title: const Text('My learning goal',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Set a daily quiz target'),
            trailing: const Icon(Icons.chevron_right_rounded, color: muted),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Learning goals will be added later.')),
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthDialog extends StatefulWidget {
  const _AuthDialog({required this.backend});

  final FirebaseBackend backend;

  @override
  State<_AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<_AuthDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_creatingAccount) {
        await widget.backend.createAccount(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        );
      } else {
        await widget.backend.signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on FirebaseBackendException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_creatingAccount ? 'Create account' : 'Sign in'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_creatingAccount) ...[
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your name'
                      : null,
                ),
                const SizedBox(height: 10),
              ],
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (value) =>
                    value == null || !value.contains('@') ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                validator: (value) => value == null || value.length < 6
                    ? 'Use at least 6 characters'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(_error!,
                      style: const TextStyle(color: Color(0xFFFF527A))),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                    _creatingAccount = !_creatingAccount;
                    _error = null;
                  }),
          child: Text(_creatingAccount ? 'I have an account' : 'Create account'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          style: FilledButton.styleFrom(backgroundColor: violet),
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_creatingAccount ? 'Create' : 'Sign in'),
        ),
      ],
    );
  }
}
