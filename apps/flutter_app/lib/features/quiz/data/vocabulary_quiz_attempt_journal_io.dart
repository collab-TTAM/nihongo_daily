import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'vocabulary_quiz_attempt_journal.dart';

/// Native file transaction store used by Windows/macOS/iOS/Linux. A per-path
/// in-process mutex plus an OS file lock serializes read/modify/write. Writes
/// use a flushed same-directory temp plus recoverable backup rename.
final class FileQuizJournalTransactions implements QuizJournalTransactions {
  FileQuizJournalTransactions({
    Directory? root,
    String namespace = 'quiz-attempts-v1',
    void Function(String stage, Object error)? onDiagnostic,
  }) : _root = root,
       _namespace = namespace,
       _onDiagnostic = onDiagnostic {
    if (!_isValidQuizJournalNamespace(namespace)) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }


  final Directory? _root;
  final String _namespace;
  final void Function(String stage, Object error)? _onDiagnostic;
  final Random _random = Random.secure();

  static final Map<String, Future<void>> _processTails = {};

  Object _safeDiagnosticError(Object error) {
    if (error is FileSystemException) {
      final code = error.osError?.errorCode;
      return FileSystemException(
        'File operation failed',
        null,
        code == null ? null : OSError('OS operation failed', code),
      );
    }
    return StateError(error.runtimeType.toString());
  }

  void _reportDiagnostic(String stage, Object error) {
    try {
      _onDiagnostic?.call(stage, _safeDiagnosticError(error));
    } on Object {
      // Diagnostics must never change storage behavior.
    }
  }

  Future<T> _withProcessLock<T>(String key, Future<T> Function() action) async {
    final previous = _processTails[key] ?? Future<void>.value();
    final release = Completer<void>();
    final tail = previous.then((_) => release.future);
    _processTails[key] = tail;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
      if (identical(_processTails[key], tail)) {
        _processTails.remove(key);
      }
    }
  }

  Future<Directory> _directory() async {
    final root = _root ?? _defaultRoot();
    await root.create(recursive: true);
    return root;
  }

  Directory _defaultRoot() {
    final environment = Platform.environment;
    final home = environment['HOME'];
    String? base;
    if (Platform.isWindows) {
      base = environment['LOCALAPPDATA'] ?? environment['APPDATA'];
    } else if (Platform.isIOS || Platform.isMacOS) {
      if (home != null && home.isNotEmpty) {
        base = _join([home, 'Library', 'Application Support']);
      }
    } else if (Platform.isLinux) {
      base =
          environment['XDG_DATA_HOME'] ??
          (home == null || home.isEmpty
              ? null
              : _join([home, '.local', 'share']));
    }
    if (base == null || base.isEmpty) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
    return Directory(_join([base, 'NihongoDaily', _namespace]));
  }

  String _join(List<String> parts) => parts.join(Platform.pathSeparator);

  @override
  Future<T> transact<T>(bool write, QuizJournalTransaction<T> operation) async {
    var stage = 'create-directory';
    try {
      final directory = await _directory();
      final path = directory.absolute.path;
      final key = Platform.isWindows ? path.toLowerCase() : path;
      stage = 'wait-process-lock';
      return await _withProcessLock(key, () async {
        RandomAccessFile? lock;
        var transactionStage = 'open-lock-file';
        var diagnosticReported = false;

        void reportDiagnostic(String name, Object error) {
          diagnosticReported = true;
          _reportDiagnostic(name, error);
        }

        try {
          final state = File(_join([directory.path, 'journal.json']));
          final backup = File(_join([directory.path, 'journal.backup']));
          final lockFile = File(_join([directory.path, 'journal.lock']));
          lock = await lockFile.open(mode: FileMode.append);
          transactionStage = 'acquire-file-lock';
          await lock.lock(FileLock.exclusive);
          transactionStage = 'recover-backup';
          await _recover(state, backup);
          String? current;
          transactionStage = 'read-state';
          if (await state.exists()) {
            if (await state.length() >
                TransactionalVocabularyQuizAttemptJournal.maxEncodedBytes) {
              throw const VocabularyQuizJournalFailure(
                VocabularyQuizJournalError.corrupt,
              );
            }
            current = await state.readAsString();
          }
          String? replacement;
          var replaced = false;
          transactionStage = 'apply-transaction';
          final value = operation(current, (next) {
            if (!write || replaced) {
              throw const VocabularyQuizJournalFailure(
                VocabularyQuizJournalError.unavailable,
              );
            }
            replacement = next;
            replaced = true;
          });
          if (replaced) {
            transactionStage = 'write-atomic';
            await _writeAtomic(
              state,
              backup,
              replacement!,
              onFailure: reportDiagnostic,
            );
          }
          return value;
        } on VocabularyQuizJournalFailure {
          rethrow;
        } on Object catch (error) {
          if (!diagnosticReported) {
            reportDiagnostic(transactionStage, error);
          }
          throw const VocabularyQuizJournalFailure(
            VocabularyQuizJournalError.unavailable,
          );
        } finally {
          if (lock != null) {
            try {
              await lock.unlock();
            } on Object {
              // The OS releases the handle lock when the descriptor closes.
            }
            try {
              await lock.close();
            } on Object {
              // Do not replace the original safe failure.
            }
          }
        }
      });
    } on VocabularyQuizJournalFailure {
      rethrow;
    } on Object catch (error) {
      _reportDiagnostic(stage, error);
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }

  Future<void> _recover(File state, File backup) async {
    if (!await state.exists() && await backup.exists()) {
      await backup.rename(state.path);
    } else if (await state.exists() && await backup.exists()) {
      await backup.delete();
    }
  }

  Future<void> _writeAtomic(
    File state,
    File backup,
    String contents, {
    required void Function(String stage, Object error) onFailure,
  }) async {
    var stage = 'write-temporary';
    try {
      final suffix =
          '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';
      final temporary = File('${state.path}.$suffix.tmp');
      await temporary.writeAsString(contents, flush: true);
      stage = 'remove-old-backup';
      if (await backup.exists()) await backup.delete();
      stage = 'backup-current-state';
      if (await state.exists()) await state.rename(backup.path);
      stage = 'promote-temporary';
      try {
        await temporary.rename(state.path);
      } on Object {
        if (!await state.exists() && await backup.exists()) {
          await backup.rename(state.path);
        }
        rethrow;
      } finally {
        if (await temporary.exists()) {
          try {
            await temporary.delete();
          } on Object {
            // Orphan temp files are ignored by the versioned reader.
          }
        }
      }
      stage = 'remove-committed-backup';
      if (await backup.exists()) {
        try {
          await backup.delete();
        } on Object {
          // The new state is committed; recovery removes this old backup later.
        }
      }
    } on Object catch (error) {
      onFailure(stage, error);
      rethrow;
    }
  }

  @override
  Future<void> close() async {}
}

QuizJournalTransactions createQuizJournalTransactions() =>
    FileQuizJournalTransactions();

QuizJournalTransactions createGrammarQuizJournalTransactions() =>
    FileQuizJournalTransactions(namespace: 'grammar-quiz-attempts-v1');

bool _isValidQuizJournalNamespace(String value) {
  if (value.isEmpty || value.length > 80) return false;
  for (final code in value.codeUnits) {
    final lower = code >= 97 && code <= 122;
    final digit = code >= 48 && code <= 57;
    if (!lower && !digit && code != 45) return false;
  }
  return true;
}

QuizJournalTransactions createGrammarQuizJournalTransactions() =>
    FileQuizJournalTransactions(namespace: 'grammar-quiz-attempts-v1');
).hasMatch(namespace)) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }

  final Directory? _root;
  final void Function(String stage, Object error)? _onDiagnostic;
  final Random _random = Random.secure();

  static final Map<String, Future<void>> _processTails = {};

  Object _safeDiagnosticError(Object error) {
    if (error is FileSystemException) {
      final code = error.osError?.errorCode;
      return FileSystemException(
        'File operation failed',
        null,
        code == null ? null : OSError('OS operation failed', code),
      );
    }
    return StateError(error.runtimeType.toString());
  }

  void _reportDiagnostic(String stage, Object error) {
    try {
      _onDiagnostic?.call(stage, _safeDiagnosticError(error));
    } on Object {
      // Diagnostics must never change storage behavior.
    }
  }

  Future<T> _withProcessLock<T>(String key, Future<T> Function() action) async {
    final previous = _processTails[key] ?? Future<void>.value();
    final release = Completer<void>();
    final tail = previous.then((_) => release.future);
    _processTails[key] = tail;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
      if (identical(_processTails[key], tail)) {
        _processTails.remove(key);
      }
    }
  }

  Future<Directory> _directory() async {
    final root = _root ?? _defaultRoot();
    await root.create(recursive: true);
    return root;
  }

  Directory _defaultRoot() {
    final environment = Platform.environment;
    final home = environment['HOME'];
    String? base;
    if (Platform.isWindows) {
      base = environment['LOCALAPPDATA'] ?? environment['APPDATA'];
    } else if (Platform.isIOS || Platform.isMacOS) {
      if (home != null && home.isNotEmpty) {
        base = _join([home, 'Library', 'Application Support']);
      }
    } else if (Platform.isLinux) {
      base =
          environment['XDG_DATA_HOME'] ??
          (home == null || home.isEmpty
              ? null
              : _join([home, '.local', 'share']));
    }
    if (base == null || base.isEmpty) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
    return Directory(_join([base, 'NihongoDaily', _namespace]));
  }

  String _join(List<String> parts) => parts.join(Platform.pathSeparator);

  @override
  Future<T> transact<T>(bool write, QuizJournalTransaction<T> operation) async {
    var stage = 'create-directory';
    try {
      final directory = await _directory();
      final path = directory.absolute.path;
      final key = Platform.isWindows ? path.toLowerCase() : path;
      stage = 'wait-process-lock';
      return await _withProcessLock(key, () async {
        RandomAccessFile? lock;
        var transactionStage = 'open-lock-file';
        var diagnosticReported = false;

        void reportDiagnostic(String name, Object error) {
          diagnosticReported = true;
          _reportDiagnostic(name, error);
        }

        try {
          final state = File(_join([directory.path, 'journal.json']));
          final backup = File(_join([directory.path, 'journal.backup']));
          final lockFile = File(_join([directory.path, 'journal.lock']));
          lock = await lockFile.open(mode: FileMode.append);
          transactionStage = 'acquire-file-lock';
          await lock.lock(FileLock.exclusive);
          transactionStage = 'recover-backup';
          await _recover(state, backup);
          String? current;
          transactionStage = 'read-state';
          if (await state.exists()) {
            if (await state.length() >
                TransactionalVocabularyQuizAttemptJournal.maxEncodedBytes) {
              throw const VocabularyQuizJournalFailure(
                VocabularyQuizJournalError.corrupt,
              );
            }
            current = await state.readAsString();
          }
          String? replacement;
          var replaced = false;
          transactionStage = 'apply-transaction';
          final value = operation(current, (next) {
            if (!write || replaced) {
              throw const VocabularyQuizJournalFailure(
                VocabularyQuizJournalError.unavailable,
              );
            }
            replacement = next;
            replaced = true;
          });
          if (replaced) {
            transactionStage = 'write-atomic';
            await _writeAtomic(
              state,
              backup,
              replacement!,
              onFailure: reportDiagnostic,
            );
          }
          return value;
        } on VocabularyQuizJournalFailure {
          rethrow;
        } on Object catch (error) {
          if (!diagnosticReported) {
            reportDiagnostic(transactionStage, error);
          }
          throw const VocabularyQuizJournalFailure(
            VocabularyQuizJournalError.unavailable,
          );
        } finally {
          if (lock != null) {
            try {
              await lock.unlock();
            } on Object {
              // The OS releases the handle lock when the descriptor closes.
            }
            try {
              await lock.close();
            } on Object {
              // Do not replace the original safe failure.
            }
          }
        }
      });
    } on VocabularyQuizJournalFailure {
      rethrow;
    } on Object catch (error) {
      _reportDiagnostic(stage, error);
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }

  Future<void> _recover(File state, File backup) async {
    if (!await state.exists() && await backup.exists()) {
      await backup.rename(state.path);
    } else if (await state.exists() && await backup.exists()) {
      await backup.delete();
    }
  }

  Future<void> _writeAtomic(
    File state,
    File backup,
    String contents, {
    required void Function(String stage, Object error) onFailure,
  }) async {
    var stage = 'write-temporary';
    try {
      final suffix =
          '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';
      final temporary = File('${state.path}.$suffix.tmp');
      await temporary.writeAsString(contents, flush: true);
      stage = 'remove-old-backup';
      if (await backup.exists()) await backup.delete();
      stage = 'backup-current-state';
      if (await state.exists()) await state.rename(backup.path);
      stage = 'promote-temporary';
      try {
        await temporary.rename(state.path);
      } on Object {
        if (!await state.exists() && await backup.exists()) {
          await backup.rename(state.path);
        }
        rethrow;
      } finally {
        if (await temporary.exists()) {
          try {
            await temporary.delete();
          } on Object {
            // Orphan temp files are ignored by the versioned reader.
          }
        }
      }
      stage = 'remove-committed-backup';
      if (await backup.exists()) {
        try {
          await backup.delete();
        } on Object {
          // The new state is committed; recovery removes this old backup later.
        }
      }
    } on Object catch (error) {
      onFailure(stage, error);
      rethrow;
    }
  }

  @override
  Future<void> close() async {}
}

QuizJournalTransactions createQuizJournalTransactions() =>
    FileQuizJournalTransactions();
