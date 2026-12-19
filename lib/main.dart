import 'package:flutter/material.dart';

import 'app_edition.dart';
import 'models.dart';
import 'sample_data.dart';
import 'services/firebase_backend.dart';
import 'screens/admin_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/ranks_screen.dart';
import 'services/google_drive_backup.dart';
import 'theme.dart';
import 'widgets/app_navigation_bar.dart';

void main() {
  runApp(const KankorApp(isPro: isProEdition));
}

class KankorApp extends StatefulWidget {
  const KankorApp({required this.isPro, super.key});

  final bool isPro;

  @override
  State<KankorApp> createState() => _KankorAppState();
}

class _KankorAppState extends State<KankorApp> {
  int _selectedTab = 0;
  final Map<String, List<QuizQuestion>> _questions = createSampleQuestions();
  final FirebaseBackend _backend = FirebaseBackend();
  final GoogleDriveBackupService _driveBackup = GoogleDriveBackupService();

  @override
  void dispose() {
    _backend.dispose();
    _driveBackup.dispose();
    super.dispose();
  }

  void _updateQuestions(String subject, List<QuizQuestion> questions) {
    setState(() => _questions[subject] = List.of(questions));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: widget.isPro ? 'Kankor Pro' : 'Kankor',
      debugShowCheckedModeBanner: false,
      theme: buildKankorTheme(),
      locale: const Locale('prs'),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: AnimatedBuilder(
        animation: _backend,
        builder: (context, _) {
          final pages = [
            HomeScreen(
              questions: _questions,
              backend: _backend,
              isPro: widget.isPro,
              onOpenAdmin: () => setState(() => _selectedTab = 3),
            ),
            RanksScreen(backend: _backend),
            ProfileScreen(
              backend: _backend,
              questions: _questions,
              driveBackup: _driveBackup,
            ),
            if (widget.isPro)
              AdminScreen(
                questionsBySubject: _questions,
                backend: _backend,
                onQuestionsChanged: _updateQuestions,
              ),
          ];
          return Scaffold(
            body: SafeArea(
              bottom: false,
              child: IndexedStack(index: _selectedTab, children: pages),
            ),
            bottomNavigationBar: AppNavigationBar(
              selectedIndex: _selectedTab,
              isPro: widget.isPro,
              onDestinationSelected: (index) =>
                  setState(() => _selectedTab = index),
            ),
          );
        },
      ),
    );
  }
}
