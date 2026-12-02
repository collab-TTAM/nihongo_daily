import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      return CapturedGrammarQuizAttemptRepository(
        captureSession: () => session,
      );
    });

final grammarQuizRoundProvider = FutureProvider.autoDispose
    .family<GrammarQuizRound, String>((ref, level) async {
      final repository = ref.watch(grammarQuizRepositoryProvider);
      final entries = await repository.load(level);
      return const GrammarQuizBuilder().build(level: level, entries: entries);
    });
