import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vocabulary_quiz_attempt_journal.dart';
import '../data/vocabulary_quiz_attempt_journal_factory.dart';
import '../data/vocabulary_quiz_attempt_repository.dart';
import '../data/vocabulary_quiz_repository.dart';
import '../domain/vocabulary_quiz.dart';

typedef VocabularyQuizRequest = ({String level, int batchIndex});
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
    Provider<VocabularyQuizAttemptRepositoryFactory>(
      (ref) {
        final journal = ref.watch(vocabularyQuizAttemptJournalProvider);
        return (session) => CapturedVocabularyQuizAttemptRepository(
          captureSession: () => session,
          journal: journal,
        );
      },
    );

final vocabularyQuizPendingAttemptsProvider =
    FutureProvider.autoDispose<VocabularyQuizPendingAttemptSnapshot?>((ref) async {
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
