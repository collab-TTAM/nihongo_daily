import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vocabulary_quiz_attempt_journal.dart';
import '../data/vocabulary_quiz_attempt_journal_factory.dart';
import '../data/vocabulary_quiz_attempt_repository.dart';
import '../data/vocabulary_quiz_repository.dart';
import '../domain/vocabulary_quiz.dart';
import '../domain/vocabulary_quiz_progress.dart';

typedef VocabularyQuizRequest = ({
  String level,
  int batchIndex,
  String? targetItemId,
});

final class CapturedVocabularyQuizTarget {
  const CapturedVocabularyQuizTarget({
    required this.ownerId,
    required this.generation,
    required this.level,
    required this.itemId,
    required bool Function() isCurrent,
  }) : _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final String level;
  final String itemId;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

typedef VocabularyQuizAttemptRepositoryFactory =
    VocabularyQuizAttemptRepository Function(CapturedReadyQuizSession session);

/// The app has no default Auth implementation. A caller that owns a verified,
/// ready Supabase session may override this capability provider.
final capturedReadyQuizSessionProvider = Provider<CapturedReadyQuizSession?>(
  (ref) => null,
);

final vocabularyQuizAttemptJournalProvider =
    Provider<VocabularyQuizAttemptJournal>((ref) {
      final journal = createVocabularyQuizAttemptJournal();
      ref.onDispose(() {
        unawaited(journal.close().catchError((_) {}));
      });
      return journal;
    });

final vocabularyQuizAttemptRepositoryFactoryProvider =
    Provider<VocabularyQuizAttemptRepositoryFactory>((ref) {
      final journal = ref.watch(vocabularyQuizAttemptJournalProvider);
      return (session) => CapturedVocabularyQuizAttemptRepository(
        captureSession: () => session,
        journal: journal,
      );
    });

final vocabularyQuizPendingAttemptsProvider =
    FutureProvider.autoDispose<VocabularyQuizPendingAttemptSnapshot?>((
      ref,
    ) async {
      final session = ref.watch(capturedReadyQuizSessionProvider);
      if (session == null || !session.isCurrent) return null;
      final factory = ref.watch(vocabularyQuizAttemptRepositoryFactoryProvider);
      final snapshot = await factory(session).loadPendingAttempts();
      return snapshot.isCurrent ? snapshot : null;
    });

final vocabularyQuizAttemptIdGeneratorProvider = Provider<String Function()>(
  (ref) => _newUuidV4,
);

final vocabularyQuizAttemptClockProvider = Provider<DateTime Function()>(
  (ref) =>
      () => DateTime.now().toUtc(),
);

final vocabularyQuizRepositoryProvider = Provider<VocabularyQuizRepository>(
  (ref) => BundledVocabularyQuizRepository(),
);

final vocabularyQuizRoundProvider = FutureProvider.autoDispose
    .family<VocabularyQuizRound, VocabularyQuizRequest>((ref, request) async {
      final repository = ref.watch(vocabularyQuizRepositoryProvider);
      final entries = await repository.load(request.level);
      return const VocabularyQuizBuilder().build(
        level: request.level,
        entries: entries,
        batchIndex: request.batchIndex,
        targetItemId: request.targetItemId,
      );
    });

final class VocabularyQuizProgressSnapshot {
  const VocabularyQuizProgressSnapshot._({
    required this.ownerId,
    required this.generation,
    required this.contentStatus,
    required this.eligibleCount,
    required this.progress,
    required bool Function() isCurrent,
  }) : _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final VocabularyQuizBuildStatus contentStatus;
  final int eligibleCount;
  final VocabularyQuizProgress progress;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

/// Loads only server-acknowledged history for one captured ready session.
/// The default app session provider remains null; no preview data is promoted
/// to saved progress.
final vocabularyQuizProgressProvider = FutureProvider.autoDispose
    .family<VocabularyQuizProgressSnapshot?, String>((ref, level) async {
      final session = ref.watch(capturedReadyQuizSessionProvider);
      if (session == null || !session.isCurrent) return null;

      final repository = ref.watch(vocabularyQuizRepositoryProvider);
      final repositoryFactory = ref.watch(
        vocabularyQuizAttemptRepositoryFactoryProvider,
      );
      final entries = await repository.load(level);
      if (!session.isCurrent) return null;

      const builder = VocabularyQuizBuilder();
      final firstRound = builder.build(level: level, entries: entries);
      final currentQuestions = <VocabularyQuizQuestion>[];
      if (firstRound.status == VocabularyQuizBuildStatus.ready) {
        final batchCount =
            (firstRound.eligibleCount +
                VocabularyQuizBuilder.maxQuestionsPerRound -
                1) ~/
            VocabularyQuizBuilder.maxQuestionsPerRound;
        for (var batchIndex = 0; batchIndex < batchCount; batchIndex++) {
          final round = batchIndex == 0
              ? firstRound
              : builder.build(
                  level: level,
                  entries: entries,
                  batchIndex: batchIndex,
                );
          if (round.status != VocabularyQuizBuildStatus.ready ||
              round.questions.isEmpty) {
            throw const FormatException(
              'Current vocabulary quiz batches are inconsistent',
            );
          }
          currentQuestions.addAll(round.questions);
        }
        if (currentQuestions.length != firstRound.eligibleCount) {
          throw const FormatException(
            'Current vocabulary quiz coverage is incomplete',
          );
        }
      }

      final history = await repositoryFactory(session).loadAllHistory(level);
      if (!session.isCurrent || !history.isCurrent) return null;
      if (history.ownerId != session.ownerId ||
          history.generation != session.generation) {
        throw const VocabularyQuizSessionChanged();
      }

      final progress = deriveVocabularyQuizProgress(
        ownerId: history.ownerId,
        level: level,
        currentQuestions: currentQuestions,
        history: history.records,
      );
      if (!session.isCurrent || !history.isCurrent) return null;

      return VocabularyQuizProgressSnapshot._(
        ownerId: history.ownerId,
        generation: history.generation,
        contentStatus: firstRound.status,
        eligibleCount: firstRound.eligibleCount,
        progress: progress,
        isCurrent: () => session.isCurrent && history.isCurrent,
      );
    });

String _newUuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
}
