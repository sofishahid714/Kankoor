import 'package:flutter/material.dart';

import '../models.dart';
import '../services/firebase_backend.dart';
import '../theme.dart';
import '../widgets/ui_helpers.dart';

class RanksScreen extends StatefulWidget {
  const RanksScreen({required this.backend, super.key});

  final FirebaseBackend backend;

  @override
  State<RanksScreen> createState() => _RanksScreenState();
}

class _RanksScreenState extends State<RanksScreen> {
  static const _samplePlayers = [
    LeaderboardEntry(
        userId: 'am', displayName: 'Ahmad M.', xp: 2840, quizzes: 12),
    LeaderboardEntry(
        userId: 'fs', displayName: 'Fatima S.', xp: 2460, quizzes: 11),
    LeaderboardEntry(
        userId: 'nk', displayName: 'Nasir K.', xp: 2125, quizzes: 9),
    LeaderboardEntry(
        userId: 'demo', displayName: 'Sk Hussainkhil', xp: 0, quizzes: 0),
    LeaderboardEntry(
        userId: 'zh', displayName: 'Zahra H.', xp: 1790, quizzes: 8),
    LeaderboardEntry(
        userId: 'mr', displayName: 'Maryam R.', xp: 1540, quizzes: 7),
  ];

  List<LeaderboardEntry> _entries = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.backend.addListener(_backendChanged);
    _loadLeaderboard();
  }

  @override
  void dispose() {
    widget.backend.removeListener(_backendChanged);
    super.dispose();
  }

  void _backendChanged() {
    if (widget.backend.isConfigured) _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    if (!widget.backend.isConfigured) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await widget.backend.loadLeaderboard();
      if (mounted) setState(() => _entries = entries);
    } on FirebaseBackendException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.backend.isConfigured ? _entries : _samplePlayers;
    final currentUserId = widget.backend.currentUser?.id;
    final currentIndex =
        entries.indexWhere((entry) => entry.userId == currentUserId);
    final rankText = currentIndex < 0
        ? 'Complete a quiz to join'
        : '#${currentIndex + 1} this week';
    final currentXp = currentIndex < 0 ? 0 : entries[currentIndex].xp;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        const Eyebrow('Keep learning, keep climbing', color: violet),
        const SizedBox(height: 8),
        Text('Ranks',
            style: Theme.of(context)
                .textTheme
                .headlineLarge
                ?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF7040DA), Color(0xFF9A6BFF)]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_rounded,
                  size: 38, color: Color(0xFFFFD166)),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your current rank',
                        style: TextStyle(
                            color: Color(0xFFE5D9FF),
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(rankText,
                        style: TextStyle(
                            fontSize: 22,
                            color: Colors.white,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              const Icon(Icons.bolt_rounded, color: Colors.white),
              const SizedBox(width: 3),
              Text('$currentXp XP',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
        const SizedBox(height: 25),
        Eyebrow(widget.backend.isConfigured ? 'Leaderboard' : 'This week'),
        const SizedBox(height: 12),
        if (_loading) const LinearProgressIndicator(color: violet),
        if (_error != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(_error!,
                  style: const TextStyle(color: Color(0xFFFF527A))),
            ),
          ),
        if (!_loading && entries.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('No quiz scores yet.',
                  style: TextStyle(color: muted)),
            ),
          ),
        ...List.generate(entries.length, (index) {
          final player = entries[index];
          final isCurrentUser = player.userId == currentUserId;
          final medalColor = switch (index) {
            0 => const Color(0xFFFFD166),
            1 => const Color(0xFFC9CBD6),
            2 => const Color(0xFFCD8A5A),
            _ => muted,
          };
          return Card(
            color: isCurrentUser ? const Color(0xFF29213B) : panel,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('${index + 1}',
                        style: TextStyle(
                            color: medalColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                  ),
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: index == 0
                        ? const Color(0xFFFFD166)
                        : violet.withValues(alpha: 0.2),
                    child: Text(_initials(player.displayName),
                        style: TextStyle(
                            color: index == 0 ? ink : violet,
                            fontSize: 12,
                            fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(player.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Text('${player.xp} XP',
                      style: TextStyle(
                          color: isCurrentUser ? violet : muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        Text(
          widget.backend.isConfigured
              ? 'Scores are shared by all players.'
              : 'Rankings are sample data for now.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 12),
        ),
      ],
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
}
