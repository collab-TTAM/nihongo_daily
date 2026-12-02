import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/grammar_quiz_attempt_journal_factory.dart';
import '../data/grammar_quiz_attempt_repository.dart';
import '../data/grammar_quiz_repository.dart';
import 'vocabulary_quiz_provider.dart';
import '../domain/grammar_quiz.dart';

final grammarQuizRepositoryProvider = Provider<GrammarQuizRepository>(
  (ref) => BundledGrammarQuizRepository(),
);

/// Uses only a caller-injected ready session; the default provider is null.
final grammarQuizAttemptRepositoryProvider =
    Provider<GrammarQuizAttemptRepository?>((ref) {
      final session = ref.watch(capturedReadyQuizSessionProvider);
      if (session == null || !session.isCurrent) return null;
      final repository = CapturedGrammarQuizAttemptRepository(
        captureSession: () => session,
        journal: createGrammarQuizAttemptJournal(),
      );
      ref.onDispose(() {
        unawaited(repository.close().catchError((_) {}));
      });
      return repository;
    });

final grammarQuizPendingAttemptsProvider =
    FutureProvider.autoDispose<GrammarQuizPendingAttemptSnapshot?>((ref) async {
      final session = ref.watch(capturedReadyQuizSessionProvider);
      if (session == null || !session.isCurrent) return null;
      final repository = ref.watch(grammarQuizAttemptRepositoryProvider);
      if (repository == null) return null;
      final snapshot = await repository.loadPendingAttempts();
      if (!session.isCurrent ||
          !snapshot.isCurrent ||
          snapshot.ownerId != session.ownerId ||
          snapshot.generation != session.generation) {
        return null;
      }
      return snapshot;
    });

final grammarQuizRoundProvider = FutureProvider.autoDispose
    .family<GrammarQuizRound, String>((ref, level) async {
      final repository = ref.watch(grammarQuizRepositoryProvider);
      final entries = await repository.load(level);
      return const GrammarQuizBuilder().build(level: level, entries: entries);
    });
