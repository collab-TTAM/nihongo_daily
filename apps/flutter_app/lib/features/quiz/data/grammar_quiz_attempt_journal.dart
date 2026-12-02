import 'dart:convert';

import '../domain/grammar_quiz.dart';
import 'vocabulary_quiz_attempt_journal.dart'
    show
        QuizJournalTransaction,
        QuizJournalTransactions,
        VocabularyQuizJournalError,
        VocabularyQuizJournalFailure;

enum GrammarQuizJournalError { unavailable, corrupt, conflict, full }

final class GrammarQuizJournalFailure implements Exception {
  const GrammarQuizJournalFailure(this.code);

  final GrammarQuizJournalError code;

  @override
  String toString() => 'GrammarQuizJournalFailure(' + code.name + ')';
}

abstract interface class GrammarQuizAttemptJournal {
  Future<void> enqueue(String ownerId, GrammarQuizAttempt attempt);
  Future<List<GrammarQuizAttempt>> loadPending(String ownerId);
  Future<void> acknowledge(String ownerId, String eventId);
  Future<void> close();
}

final class _OwnedGrammarQuizAttempt {
  const _OwnedGrammarQuizAttempt({
    required this.ownerId,
    required this.attempt,
  });

  final String ownerId;
  final GrammarQuizAttempt attempt;
}

/// A bounded, owner-partitioned write-before-dispatch journal. Only immutable
/// owner-free grammar request snapshots are persisted; Auth credentials never
/// enter this component. Native and browser stores commit each state atomically.
final class TransactionalGrammarQuizAttemptJournal
    implements GrammarQuizAttemptJournal {
  TransactionalGrammarQuizAttemptJournal(this._transactions);

  static const formatVersion = 'nd-grammar-quiz-journal-1';
  static const maxPendingPerOwner = 100;
  static const maxPendingTotal = 500;
  static const maxEncodedBytes = 2 * 1024 * 1024;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  final QuizJournalTransactions _transactions;
  bool _closed = false;

  @override
  Future<void> enqueue(String ownerId, GrammarQuizAttempt attempt) async {
    _requireUuid(ownerId);
    final encodedAttempt = jsonEncode(attempt.toJson());
    await _transact<void>(true, (current, replace) {
      final records = _decode(current);
      for (final record in records) {
        if (record.ownerId == ownerId &&
            record.attempt.eventId == attempt.eventId) {
          if (jsonEncode(record.attempt.toJson()) != encodedAttempt) {
            throw const VocabularyQuizJournalFailure(
              VocabularyQuizJournalError.conflict,
            );
          }
          return;
        }
      }
      final ownerCount = records
          .where((record) => record.ownerId == ownerId)
          .length;
      if (ownerCount >= maxPendingPerOwner ||
          records.length >= maxPendingTotal) {
        throw const VocabularyQuizJournalFailure(
          VocabularyQuizJournalError.full,
        );
      }
      records.add(
        _OwnedGrammarQuizAttempt(
          ownerId: ownerId,
          attempt: GrammarQuizAttempt.fromJson(attempt.toJson()),
        ),
      );
      replace(_encode(records));
    });
  }

  @override
  Future<List<GrammarQuizAttempt>> loadPending(String ownerId) async {
    _requireUuid(ownerId);
    return _transact<List<GrammarQuizAttempt>>(false, (current, _) {
      final attempts = _decode(current)
          .where((record) => record.ownerId == ownerId)
          .map((record) => record.attempt)
          .toList();
      attempts.sort((left, right) {
        final time = left.completedAt.compareTo(right.completedAt);
        return time == 0 ? left.eventId.compareTo(right.eventId) : time;
      });
      return List.unmodifiable(attempts);
    });
  }

  @override
  Future<void> acknowledge(String ownerId, String eventId) async {
    _requireUuid(ownerId);
    _requireUuid(eventId);
    await _transact<void>(true, (current, replace) {
      final records = _decode(current);
      final remaining = records
          .where(
            (record) =>
                record.ownerId != ownerId || record.attempt.eventId != eventId,
          )
          .toList();
      if (remaining.length != records.length) {
        replace(_encode(remaining));
      }
    });
  }

  Future<T> _transact<T>(
    bool write,
    QuizJournalTransaction<T> operation,
  ) async {
    if (_closed) {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
    try {
      return await _transactions.transact(write, operation);
    } on GrammarQuizJournalFailure {
      rethrow;
    } on VocabularyQuizJournalFailure catch (error) {
      throw GrammarQuizJournalFailure(_mapStorageError(error.code));
    } on Object {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
  }

  GrammarQuizJournalError _mapStorageError(VocabularyQuizJournalError error) {
    switch (error) {
      case VocabularyQuizJournalError.unavailable:
        return GrammarQuizJournalError.unavailable;
      case VocabularyQuizJournalError.corrupt:
        return GrammarQuizJournalError.corrupt;
      case VocabularyQuizJournalError.conflict:
        return GrammarQuizJournalError.conflict;
      case VocabularyQuizJournalError.full:
        return GrammarQuizJournalError.full;
    }
  }

  List<_OwnedGrammarQuizAttempt> _decode(String? current) {
    if (current == null) return <_OwnedGrammarQuizAttempt>[];
    if (current.length > maxEncodedBytes) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.corrupt,
      );
    }
    try {
      final state = _strictObject(jsonDecode(current), {
        'format_version',
        'records',
      });
      final rawRecords = state['records'];
      if (state['format_version'] != formatVersion ||
          rawRecords is! List ||
          rawRecords.length > maxPendingTotal) {
        throw const FormatException();
      }
      final records = <_OwnedGrammarQuizAttempt>[];
      final seen = <String>{};
      for (final raw in rawRecords) {
        final item = _strictObject(raw, {'owner_id', 'attempt'});
        final ownerId = item['owner_id'];
        if (ownerId is! String || !_uuid.hasMatch(ownerId)) {
          throw const FormatException();
        }
        final attempt = GrammarQuizAttempt.fromJson(item['attempt']);
        if (!seen.add(ownerId + '|' + attempt.eventId)) {
          throw const FormatException();
        }
        records.add(
          _OwnedGrammarQuizAttempt(ownerId: ownerId, attempt: attempt),
        );
      }
      final counts = <String, int>{};
      for (final record in records) {
        final count = (counts[record.ownerId] ?? 0) + 1;
        if (count > maxPendingPerOwner) throw const FormatException();
        counts[record.ownerId] = count;
      }
      return records;
    } on VocabularyQuizJournalFailure {
      rethrow;
    } on Object {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.corrupt,
      );
    }
  }

  String _encode(List<_OwnedGrammarQuizAttempt> records) {
    final encoded = jsonEncode({
      'format_version': formatVersion,
      'records': [
        for (final record in records)
          {'owner_id': record.ownerId, 'attempt': record.attempt.toJson()},
      ],
    });
    if (encoded.length > maxEncodedBytes) {
      throw const VocabularyQuizJournalFailure(VocabularyQuizJournalError.full);
    }
    return encoded;
  }

  Map<String, Object?> _strictObject(Object? value, Set<String> fields) {
    if (value is! Map) throw const FormatException();
    final result = <String, Object?>{};
    for (final entry in value.entries) {
      if (entry.key is! String) throw const FormatException();
      result[entry.key as String] = entry.value;
    }
    if (result.length != fields.length || !fields.every(result.containsKey)) {
      throw const FormatException();
    }
    return result;
  }

  void _requireUuid(String value) {
    if (!_uuid.hasMatch(value)) {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.corrupt,
      );
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _transactions.close();
    } on Object {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
  }
}
Formatted 1 file (1 changed) in 0.32 seconds.
