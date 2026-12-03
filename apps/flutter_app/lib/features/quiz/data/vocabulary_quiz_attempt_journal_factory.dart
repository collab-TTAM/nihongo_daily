import 'vocabulary_quiz_attempt_journal.dart';
import 'vocabulary_quiz_attempt_journal_stub.dart'
    if (dart.library.io) 'vocabulary_quiz_attempt_journal_io.dart'
    if (dart.library.js_interop) 'vocabulary_quiz_attempt_journal_web.dart'
    as platform;

/// Opens only the platform's durable local journal. Unsupported platforms fail
/// closed; there is no in-memory or plaintext-token fallback.
VocabularyQuizAttemptJournal createVocabularyQuizAttemptJournal() =>
    TransactionalVocabularyQuizAttemptJournal(
      platform.createQuizJournalTransactions(),
    );
