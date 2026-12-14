import 'dart:async';
import 'dart:js_interop';

import 'vocabulary_quiz_attempt_journal.dart';

@JS('indexedDB')
external _Factory? get _factory;

extension type _Factory(JSObject _) implements JSObject {
  external _OpenRequest open(String name, int version);
}

extension type _Request(JSObject _) implements JSObject {
  external JSAny? get result;
  external set onsuccess(JSFunction listener);
  external set onerror(JSFunction listener);
}

extension type _OpenRequest(JSObject _) implements _Request {
  external _Transaction? get transaction;
  external set onupgradeneeded(JSFunction listener);
  external set onblocked(JSFunction listener);
}

extension type _Database(JSObject _) implements JSObject {
  external _ObjectStore createObjectStore(String name);
  external _Transaction transaction(String store, String mode);
  external set onversionchange(JSFunction listener);
  external set onclose(JSFunction listener);
  external void close();
}

extension type _Transaction(JSObject _) implements JSObject {
  external _ObjectStore objectStore(String name);
  external set oncomplete(JSFunction listener);
  external set onabort(JSFunction listener);
  external set onerror(JSFunction listener);
  external void abort();
}

extension type _ObjectStore(JSObject _) implements JSObject {
  @JS('get')
  external _Request read(JSAny key);

  @JS('put')
  external _Request write(JSAny value, JSAny key);
}

/// IndexedDB serializes read/modify/write in one readwrite transaction, so
/// browser tabs cannot overwrite a newer pending attempt snapshot.
final class IndexedDbQuizJournalTransactions
    implements QuizJournalTransactions {
  IndexedDbQuizJournalTransactions({
    this.databaseName = 'nihongo-daily-quiz-journal-v1',
  }) {
    if (!RegExp(r'^[a-z0-9-]{1,80}$').hasMatch(databaseName)) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }

  final String databaseName;
  Future<_Database>? _databaseFuture;
  bool _closed = false;

  Future<_Database> _open() async {
    final existing = _databaseFuture;
    if (existing != null) return existing;
    final opening = _openDatabase();
    _databaseFuture = opening;
    try {
      return await opening;
    } on Object {
      if (identical(_databaseFuture, opening)) _databaseFuture = null;
      rethrow;
    }
  }

  Future<_Database> _openDatabase() async {
    final completer = Completer<_Database>();
    try {
      final factory = _factory;
      if (factory == null || _closed) {
        throw const VocabularyQuizJournalFailure(
          VocabularyQuizJournalError.unavailable,
        );
      }
      final request = factory.open(databaseName, 1);
      void fail() {
        if (!completer.isCompleted) {
          completer.completeError(
            const VocabularyQuizJournalFailure(
              VocabularyQuizJournalError.unavailable,
            ),
          );
        }
      }

      request.onupgradeneeded = ((JSAny? _) {
        try {
          _Database(request.result! as JSObject).createObjectStore('journal');
        } on Object {
          try {
            request.transaction?.abort();
          } on Object {
            // The upgrade transaction is already aborted.
          }
          fail();
        }
      }).toJS;
      request.onerror = ((JSAny? _) => fail()).toJS;
      request.onblocked = ((JSAny? _) => fail()).toJS;
      request.onsuccess = ((JSAny? _) {
        try {
          final database = _Database(request.result! as JSObject);
          if (completer.isCompleted || _closed) {
            database.close();
            if (!completer.isCompleted) fail();
          } else {
            database.onversionchange = ((JSAny? _) {
              _closed = true;
              database.close();
            }).toJS;
            database.onclose = ((JSAny? _) {
              _closed = true;
            }).toJS;
            completer.complete(database);
          }
        } on Object {
          fail();
        }
      }).toJS;
      return await completer.future;
    } on VocabularyQuizJournalFailure {
      rethrow;
    } on Object {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }

  @override
  Future<T> transact<T>(bool write, QuizJournalTransaction<T> operation) async {
    if (_closed) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
    final database = await _open();
    final done = Completer<T>();
    Object? failure;
    late T value;
    var ready = false;
    try {
      final transaction = database.transaction(
        'journal',
        write ? 'readwrite' : 'readonly',
      );
      void fail() {
        if (!done.isCompleted) {
          done.completeError(
            failure ??
                const VocabularyQuizJournalFailure(
                  VocabularyQuizJournalError.unavailable,
                ),
          );
        }
      }

      transaction.onabort = ((JSAny? _) => fail()).toJS;
      transaction.onerror = ((JSAny? _) {
        failure ??= const VocabularyQuizJournalFailure(
          VocabularyQuizJournalError.unavailable,
        );
      }).toJS;
      transaction.oncomplete = ((JSAny? _) {
        if (done.isCompleted) return;
        if (!ready || failure != null || _closed) {
          fail();
        } else {
          done.complete(value);
        }
      }).toJS;
      final store = transaction.objectStore('journal');
      final read = store.read('state'.toJS);
      read.onerror = ((JSAny? _) {
        failure ??= const VocabularyQuizJournalFailure(
          VocabularyQuizJournalError.unavailable,
        );
      }).toJS;
      read.onsuccess = ((JSAny? _) {
        try {
          final raw = read.result;
          if (raw != null && !raw.isA<JSString>()) {
            throw const VocabularyQuizJournalFailure(
              VocabularyQuizJournalError.corrupt,
            );
          }
          value = operation(raw == null ? null : (raw as JSString).toDart, (
            next,
          ) {
            if (!write || _closed) {
              throw const VocabularyQuizJournalFailure(
                VocabularyQuizJournalError.unavailable,
              );
            }
            store.write(next.toJS, 'state'.toJS);
          });
          ready = true;
        } on Object catch (error) {
          failure = error is VocabularyQuizJournalFailure
              ? error
              : const VocabularyQuizJournalFailure(
                  VocabularyQuizJournalError.unavailable,
                );
          try {
            transaction.abort();
          } on Object {
            fail();
          }
        }
      }).toJS;
      return await done.future;
    } on VocabularyQuizJournalFailure {
      rethrow;
    } on Object {
      if (!done.isCompleted) {
        done.completeError(
          const VocabularyQuizJournalFailure(
            VocabularyQuizJournalError.unavailable,
          ),
        );
      }
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    final pending = _databaseFuture;
    if (pending == null) return;
    try {
      final database = await pending;
      database.close();
    } on Object {
      // No secret or raw browser exception is exposed.
    }
  }
}

QuizJournalTransactions createQuizJournalTransactions() =>
    IndexedDbQuizJournalTransactions();

QuizJournalTransactions createGrammarQuizJournalTransactions() =>
    IndexedDbQuizJournalTransactions(
      databaseName: 'nihongo-daily-grammar-quiz-journal-v1',
    );

QuizJournalTransactions createIndexedDbQuizJournalTransactions({
  String databaseName = 'nihongo-daily-quiz-journal-v1',
}) => IndexedDbQuizJournalTransactions(databaseName: databaseName);
