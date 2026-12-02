import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/grammar_quiz_attempt_journal_factory.dart';
import '../data/grammar_quiz_attempt_repository.dart';
import '../data/grammar_quiz_history_repository.dart';
import '../data/grammar_quiz_repository.dart';
import 'vocabulary_quiz_provider.dart';
import '../domain/grammar_quiz.dart';
import '../domain/grammar_quiz_progress.dart';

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


/// Loads only server-confirmed grammar attempts for one captured ready session.
/// The default app session provider remains null.
final grammarQuizHistoryProvider = FutureProvider.autoDispose
    .family<GrammarQuizHistorySnapshot?, String>((ref, level) async {
      final session = ref.watch(capturedReadyQuizSessionProvider);
      if (session == null || !session.isCurrent) return null;

      final repository = CapturedGrammarQuizHistoryRepository(
        captureSession: () => session,
      );
      final snapshot = await repository.loadAllHistory(level);
      if (!session.isCurrent || !snapshot.isCurrent) return null;
      if (snapshot.ownerId != session.ownerId ||
          snapshot.generation != session.generation) {
        throw const GrammarQuizHistorySessionChanged();
      }
      return snapshot;
    });


final class GrammarQuizProgressSnapshot {
  const GrammarQuizProgressSnapshot._({
    required this.ownerId,
    required this.generation,
    required this.contentAvailable,
    required this.progress,
    required bool Function() isCurrent,
  }) : _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final bool contentAvailable;
  final GrammarQuizProgress progress;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

/// Loads server-confirmed grammar history through the captured ready session.
/// N4 history remains readable without loading or substituting N4 curriculum.
final grammarQuizProgressProvider = FutureProvider.autoDispose
    .family<GrammarQuizProgressSnapshot?, String>((ref, level) async {
      final session = ref.watch(capturedReadyQuizSessionProvider);
      if (session == null || !session.isCurrent) return null;
      final historyFuture = ref.watch(grammarQuizHistoryProvider(level).future);
      final repository = ref.watch(grammarQuizRepositoryProvider);

      final history = await historyFuture;
      if (history == null || !session.isCurrent || !history.isCurrent) {
        return null;
      }
      if (history.ownerId != session.ownerId ||
          history.generation != session.generation) {
        throw const GrammarQuizHistorySessionChanged();
      }

      final currentQuestions = <GrammarQuizQuestion>[];
      var contentAvailable = true;
      try {
        final entries = await repository.load(level);
        if (!session.isCurrent || !history.isCurrent) return null;

        const builder = GrammarQuizBuilder();
        final firstRound = builder.build(level: level, entries: entries);
        if (firstRound.status == GrammarQuizBuildStatus.ready) {
          final batchCount =
              (firstRound.eligibleCount +
                  GrammarQuizBuilder.maxQuestionsPerRound -
                  1) ~/
              GrammarQuizBuilder.maxQuestionsPerRound;
          for (var batchIndex = 0; batchIndex < batchCount; batchIndex++) {
            final round = batchIndex == 0
                ? firstRound
                : builder.build(
                    level: level,
                    entries: entries,
                    batchIndex: batchIndex,
                  );
            if (round.status != GrammarQuizBuildStatus.ready ||
                round.questions.isEmpty) {
              throw const FormatException(
                'Current grammar quiz batches are inconsistent',
              );
            }
            currentQuestions.addAll(round.questions);
          }
          if (currentQuestions.length != firstRound.eligibleCount) {
            throw const FormatException(
              'Current grammar quiz coverage is incomplete',
            );
          }
        }
      } on GrammarQuizContentUnavailable {
        if (level != 'N4') rethrow;
        contentAvailable = false;
      }

      if (!session.isCurrent || !history.isCurrent) return null;
      final progress = deriveGrammarQuizProgress(
        level: level,
        currentQuestions: currentQuestions,
        history: history.records,
      );
      if (!session.isCurrent || !history.isCurrent) return null;

      return GrammarQuizProgressSnapshot._(
        ownerId: history.ownerId,
        generation: history.generation,
        contentAvailable: contentAvailable,
        progress: progress,
        isCurrent: () => session.isCurrent && history.isCurrent,
      );
    });
