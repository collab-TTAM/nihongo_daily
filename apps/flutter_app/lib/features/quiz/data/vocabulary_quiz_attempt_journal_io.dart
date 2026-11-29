import 'dart:io';
import 'dart:math';

import 'vocabulary_quiz_attempt_journal.dart';

/// Native file transaction store used by Windows/macOS/iOS/Linux. The lock is
/// process-shared; writes use a flushed same-directory temp plus recoverable
/// backup rename, so an interrupted replacement keeps either old or new state.
final class FileQuizJournalTransactions implements QuizJournalTransactions {
  FileQuizJournalTransactions({Directory? root}) : _root = root;

  final Directory? _root;
  final Random _random = Random.secure();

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
    return Directory(_join([base, 'NihongoDaily', 'quiz-attempts-v1']));
  }

  String _join(List<String> parts) => parts.join(Platform.pathSeparator);

  @override
  Future<T> transact<T>(bool write, QuizJournalTransaction<T> operation) async {
    RandomAccessFile? lock;
    try {
      final directory = await _directory();
      final state = File(_join([directory.path, 'journal.json']));
      final backup = File(_join([directory.path, 'journal.backup']));
      final lockFile = File(_join([directory.path, 'journal.lock']));
      lock = await lockFile.open(mode: FileMode.append);
      await lock.lock(FileLock.exclusive);
      await _recover(state, backup);
      String? current;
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
        await _writeAtomic(state, backup, replacement!);
      }
      return value;
    } on VocabularyQuizJournalFailure {
      rethrow;
    } on Object {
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
  }

  Future<void> _recover(File state, File backup) async {
    if (!await state.exists() && await backup.exists()) {
      await backup.rename(state.path);
    } else if (await state.exists() && await backup.exists()) {
      await backup.delete();
    }
  }

  Future<void> _writeAtomic(File state, File backup, String contents) async {
    final suffix =
        '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';
    final temporary = File('${state.path}.$suffix.tmp');
    await temporary.writeAsString(contents, flush: true);
    if (await backup.exists()) await backup.delete();
    if (await state.exists()) await state.rename(backup.path);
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
    if (await backup.exists()) {
      try {
        await backup.delete();
      } on Object {
        // The new state is committed; recovery removes this old backup later.
      }
    }
  }

  @override
  Future<void> close() async {}
}

QuizJournalTransactions createQuizJournalTransactions() =>
    FileQuizJournalTransactions();
