import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/grammar_quiz_repository.dart';
import '../domain/grammar_quiz.dart';

final grammarQuizRepositoryProvider = Provider<GrammarQuizRepository>(
  (ref) => BundledGrammarQuizRepository(),
);

final grammarQuizRoundProvider = FutureProvider.autoDispose
    .family<GrammarQuizRound, String>((ref, level) async {
      final repository = ref.watch(grammarQuizRepositoryProvider);
      final entries = await repository.load(level);
      return const GrammarQuizBuilder().build(level: level, entries: entries);
    });
