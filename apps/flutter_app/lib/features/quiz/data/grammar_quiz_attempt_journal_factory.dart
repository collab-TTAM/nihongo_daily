import 'grammar_quiz_attempt_journal.dart';
import 'vocabulary_quiz_attempt_journal_stub.dart'
    if (dart.library.io) 'vocabulary_quiz_attempt_journal_io.dart'
    if (dart.library.js_interop) 'vocabulary_quiz_attempt_journal_web.dart'
    as platform;

/// Opens a separate durable grammar queue. Unsupported platforms fail closed.
GrammarQuizAttemptJournal createGrammarQuizAttemptJournal() =>
    TransactionalGrammarQuizAttemptJournal(
      platform.createGrammarQuizJournalTransactions(),
    );
