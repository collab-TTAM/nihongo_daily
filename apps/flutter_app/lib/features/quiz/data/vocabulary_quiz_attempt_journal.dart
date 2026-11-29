import 'dart:convert';

import '../domain/vocabulary_quiz.dart';
import '../domain/vocabulary_quiz_progress.dart';

enum VocabularyQuizJournalError { unavailable, corrupt, conflict, full }

final class VocabularyQuizJournalFailure implements Exception {
  const VocabularyQuizJournalFailure(this.code);

  final VocabularyQuizJournalError code;

  @override
  String toString() => 'VocabularyQuizJournalFailure(${code.name})';
}

typedef QuizJournalTransaction<T> =
    T Function(String? current, void Function(String next) replace);

abstract interface class QuizJournalTransactions {
  Future<T> transact<T>(bool write, QuizJournalTransaction<T> operation);
  Future<void> close();
}

abstract interface class VocabularyQuizAttemptJournal {
  Future<void> enqueue(String ownerId, VocabularyQuizAttempt attempt);
  Future<List<VocabularyQuizAttempt>> loadPending(String ownerId);
  Future<void> acknowledge(String ownerId, String eventId);
  Future<void> close();
}

/// A bounded, owner-partitioned write-before-dispatch journal. Only immutable
/// owner-free quiz request snapshots are stored; Auth credentials never enter
/// this component. Each transaction commits the whole versioned state atomically.
final class TransactionalVocabularyQuizAttemptJournal
    implements VocabularyQuizAttemptJournal {
  TransactionalVocabularyQuizAttemptJournal(this._transactions);

  static const formatVersion = 'nd-quiz-journal-1';
  static const maxPendingPerOwner = 100;
  static const maxPendingTotal = 500;
  static const maxEncodedBytes = 2 * 1024 * 1024;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  final QuizJournalTransactions _transactions;
  bool _closed = false;

  @override
  Future<void> enqueue(String ownerId, VocabularyQuizAttempt attempt) async {
    _requireUuid(ownerId);
    final payload = attempt.toJson();
    final encodedAttempt = jsonEncode(payload);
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
      final ownerCount = records.where((record) => record.ownerId == ownerId).length;
      if (ownerCount >= maxPendingPerOwner ||
          records.length >= maxPendingTotal) {
        throw const VocabularyQuizJournalFailure(
          VocabularyQuizJournalError.full,
        );
      }
      records.add(
        OwnedVocabularyQuizAttempt(ownerId: ownerId, attempt: attempt),
      );
      replace(_encode(records));
    });
  }

  @override
  Future<List<VocabularyQuizAttempt>> loadPending(String ownerId) async {
    _requireUuid(ownerId);
    return _transact<List<VocabularyQuizAttempt>>(false, (current, _) {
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
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
    try {
      return await _transactions.transact(write, operation);
    } on VocabularyQuizJournalFailure {
      rethrow;
    } on Object {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }

  List<OwnedVocabularyQuizAttempt> _decode(String? current) {
    if (current == null) return const [];
    if (current.length > maxEncodedBytes) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.corrupt,
      );
    }
    try {
      final state = _strictObject(current.isEmpty ? null : jsonDecode(current), {
        'format_version',
        'records',
      });
      final rawRecords = state['records'];
      if (state['format_version'] != formatVersion ||
          rawRecords is! List ||
          rawRecords.length > maxPendingTotal) {
        throw const FormatException();
      }
      final records = <OwnedVocabularyQuizAttempt>[];
      final seen = <String>{};
      for (final raw in rawRecords) {
        final item = _strictObject(raw, {'owner_id', 'attempt'});
        final ownerId = item['owner_id'];
        if (ownerId is! String || !_uuid.hasMatch(ownerId)) {
          throw const FormatException();
        }
        final attempt = VocabularyQuizAttempt.fromJson(item['attempt']);
        if (!seen.add('$ownerId|${attempt.eventId}')) {
          throw const FormatException();
        }
        records.add(
          OwnedVocabularyQuizAttempt(ownerId: ownerId, attempt: attempt),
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

  String _encode(List<OwnedVocabularyQuizAttempt> records) {
    final encoded = jsonEncode({
      'format_version': formatVersion,
      'records': [
        for (final record in records)
          {
            'owner_id': record.ownerId,
            'attempt': record.attempt.toJson(),
          },
      ],
    });
    if (encoded.length > maxEncodedBytes) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.full,
      );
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
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.corrupt,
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
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
  }
}
