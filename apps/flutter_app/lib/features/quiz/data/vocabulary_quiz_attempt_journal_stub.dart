import 'vocabulary_quiz_attempt_journal.dart';

final class _UnavailableQuizJournalTransactions
    implements QuizJournalTransactions {
  @override
  Future<T> transact<T>(bool write, QuizJournalTransaction<T> operation) async {
    throw const VocabularyQuizJournalFailure(
      VocabularyQuizJournalError.unavailable,
    );
  }

  @override
  Future<void> close() async {}
}

QuizJournalTransactions createQuizJournalTransactions() =>
    _UnavailableQuizJournalTransactions();


QuizJournalTransactions createGrammarQuizJournalTransactions() =>
    _UnavailableQuizJournalTransactions();
