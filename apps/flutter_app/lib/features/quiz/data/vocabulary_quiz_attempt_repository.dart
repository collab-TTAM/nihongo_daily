import '../domain/vocabulary_quiz_progress.dart';
import 'vocabulary_quiz_attempt_journal.dart';

typedef CapturedQuizRpc =
    Future<Object?> Function(
      String functionName,
      Map<String, Object?> parameters,
    );

typedef QuizSessionCurrentCheck = bool Function(String ownerId, int generation);

/// A short-lived capability supplied by the ready-session owner.
///
/// The RPC callback must already be bound to this captured session. This
/// object stores no URL, key, access token or refresh token.
final class CapturedReadyQuizSession {
  CapturedReadyQuizSession({
    required this.ownerId,
    required this.generation,
    required QuizSessionCurrentCheck isCurrent,
    required CapturedQuizRpc rpc,
  }) : _isCurrent = isCurrent,
       _rpc = rpc {
    _requireUuid(ownerId);
    if (generation < 0) {
      throw ArgumentError.value(generation, 'generation');
    }
  }

  final String ownerId;
  final int generation;
  final QuizSessionCurrentCheck _isCurrent;
  final CapturedQuizRpc _rpc;

  bool get isCurrent {
    try {
      return _isCurrent(ownerId, generation);
    } catch (_) {
      return false;
    }
  }

  Future<Object?> callRpc(
    String functionName,
    Map<String, Object?> parameters,
  ) => _rpc(functionName, parameters);
}

final class VocabularyQuizSessionUnavailable implements Exception {
  const VocabularyQuizSessionUnavailable();

  @override
  String toString() => 'Chưa có phiên đăng nhập sẵn sàng.';
}

final class VocabularyQuizSessionChanged implements Exception {
  const VocabularyQuizSessionChanged();

  @override
  String toString() => 'Phiên đăng nhập đã thay đổi. Hãy tải lại dữ liệu.';
}

final class VocabularyQuizHistoryTooLarge implements Exception {
  const VocabularyQuizHistoryTooLarge();

  @override
  String toString() => 'Lịch sử quá lớn để tải trong một lần.';
}

final class VocabularyQuizRepositoryFailure implements Exception {
  const VocabularyQuizRepositoryFailure({
    required this.code,
    required this.messageVi,
    required this.retryable,
  });

  final String code;
  final String messageVi;
  final bool retryable;

  @override
  String toString() => messageVi;
}

final class VocabularyQuizAttemptReceipt {
  const VocabularyQuizAttemptReceipt({
    required this.eventId,
    required this.level,
    required this.completedAt,
    required this.answerCount,
    required this.correctCount,
  });

  final String eventId;
  final String level;
  final DateTime completedAt;
  final int answerCount;
  final int correctCount;
}

final class OwnedVocabularyQuizAttemptReceipt {
  const OwnedVocabularyQuizAttemptReceipt._({
    required this.ownerId,
    required this.generation,
    required this.receipt,
    required bool Function() isCurrent,
  }) : _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final VocabularyQuizAttemptReceipt receipt;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

final class VocabularyQuizHistorySnapshot {
  VocabularyQuizHistorySnapshot._({
    required this.ownerId,
    required this.generation,
    required List<OwnedVocabularyQuizAttempt> records,
    required bool Function() isCurrent,
  }) : records = List.unmodifiable(records),
       _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final List<OwnedVocabularyQuizAttempt> records;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

final class VocabularyQuizPendingAttemptSnapshot {
  VocabularyQuizPendingAttemptSnapshot._({
    required this.ownerId,
    required this.generation,
    required List<OwnedVocabularyQuizAttempt> records,
    required bool Function() isCurrent,
  }) : records = List.unmodifiable(records),
       _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final List<OwnedVocabularyQuizAttempt> records;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

abstract interface class VocabularyQuizAttemptRepository {
  Future<OwnedVocabularyQuizAttemptReceipt> submit(
    VocabularyQuizAttempt attempt,
  );

  Future<VocabularyQuizPendingAttemptSnapshot> loadPendingAttempts();

  Future<VocabularyQuizHistorySnapshot> loadAllHistory(String level);
}

/// Typed adapter over the existing owner-derived Supabase RPCs.
///
/// It captures one ready session for the whole operation. A caller must check
/// the returned snapshot/receipt's isCurrent before publishing UI state.
final class CapturedVocabularyQuizAttemptRepository
    implements VocabularyQuizAttemptRepository {
  CapturedVocabularyQuizAttemptRepository({
    required CapturedReadyQuizSession? Function() captureSession,
    required VocabularyQuizAttemptJournal journal,
  }) : _captureSession = captureSession,
       _journal = journal;

  static const _pageSize = 100;
  static const _maxPages = 100;
  static const _maxRecords = 10000;

  final CapturedReadyQuizSession? Function() _captureSession;
  final VocabularyQuizAttemptJournal _journal;

  @override
  Future<OwnedVocabularyQuizAttemptReceipt> submit(
    VocabularyQuizAttempt attempt,
  ) async {
    final request = attempt.toJson();
    final session = _capture();
    try {
      await _journal.enqueue(session.ownerId, attempt);
    } on VocabularyQuizJournalFailure catch (error) {
      throw _journalFailure(error);
    }
    _requireCurrent(session);

    final raw = await _invoke(session, 'submit_vocabulary_quiz_attempt', {
      'p_request': request,
    });
    final response = _readObject(raw);
    _throwRpcFailure(response);
    final receipt = _parseReceipt(response, attempt);
    _requireCurrent(session);

    try {
      await _journal.acknowledge(session.ownerId, attempt.eventId);
    } on VocabularyQuizJournalFailure catch (error) {
      throw _journalFailure(error, afterReceipt: true);
    }
    _requireCurrent(session);

    return OwnedVocabularyQuizAttemptReceipt._(
      ownerId: session.ownerId,
      generation: session.generation,
      receipt: receipt,
      isCurrent: () => session.isCurrent,
    );
  }

  @override
  Future<VocabularyQuizPendingAttemptSnapshot> loadPendingAttempts() async {
    final session = _capture();
    try {
      final attempts = await _journal.loadPending(session.ownerId);
      _requireCurrent(session);
      return VocabularyQuizPendingAttemptSnapshot._(
        ownerId: session.ownerId,
        generation: session.generation,
        records: [
          for (final attempt in attempts)
            OwnedVocabularyQuizAttempt(
              ownerId: session.ownerId,
              attempt: attempt,
            ),
        ],
        isCurrent: () => session.isCurrent,
      );
    } on VocabularyQuizJournalFailure catch (error) {
      throw _journalFailure(error);
    }
  }

  VocabularyQuizRepositoryFailure _journalFailure(
    VocabularyQuizJournalFailure error, {
    bool afterReceipt = false,
  }) {
    switch (error.code) {
      case VocabularyQuizJournalError.conflict:
        return const VocabularyQuizRepositoryFailure(
          code: 'SYNC_CONFLICT',
          messageVi:
              'Mã lượt kiểm tra đã tồn tại với dữ liệu khác. Bản chờ được giữ nguyên.',
          retryable: false,
        );
      case VocabularyQuizJournalError.full:
        return const VocabularyQuizRepositoryFailure(
          code: 'LOCAL_STORAGE_FULL',
          messageVi:
              'Hàng đợi kiểm tra trên thiết bị đã đầy. Chưa gửi lượt mới.',
          retryable: false,
        );
      case VocabularyQuizJournalError.corrupt:
        return VocabularyQuizRepositoryFailure(
          code: 'LOCAL_STORAGE_CORRUPT',
          messageVi: afterReceipt
              ? 'Máy chủ đã xác nhận kết quả, nhưng dữ liệu chờ trên thiết bị bị lỗi.'
              : 'Dữ liệu kiểm tra chờ trên thiết bị không hợp lệ; kết quả chưa được gửi.',
          retryable: false,
        );
      case VocabularyQuizJournalError.unavailable:
        return VocabularyQuizRepositoryFailure(
          code: 'LOCAL_STORAGE_UNAVAILABLE',
          messageVi: afterReceipt
              ? 'Máy chủ đã xác nhận nhưng hàng đợi trên thiết bị chưa thể cập nhật.'
              : 'Không thể lưu kết quả kiểm tra an toàn trên thiết bị.',
          retryable: true,
        );
    }
  }

  @override
  Future<VocabularyQuizHistorySnapshot> loadAllHistory(String level) async {
    if (level != 'N5' && level != 'N4') {
      throw const FormatException('Unsupported JLPT level');
    }

    final session = _capture();
    final records = <OwnedVocabularyQuizAttempt>[];
    final seenEventIds = <String>{};
    final seenCursors = <String>{};
    _HistoryCursor? cursor;

    for (var pageIndex = 0; pageIndex < _maxPages; pageIndex++) {
      final raw =
          await _invoke(session, 'get_vocabulary_quiz_attempt_history', {
            'p_level': level,
            'p_before_completed_at': cursor?.completedAtWire,
            'p_before_event_id': cursor?.eventId,
            'p_limit': _pageSize,
          });
      final response = _readObject(raw);
      _throwRpcFailure(response);
      final page = _parseHistoryPage(
        response,
        ownerId: session.ownerId,
        level: level,
      );

      if (records.isNotEmpty && page.items.isNotEmpty) {
        if (_compareHistoryOrder(
              records.last.attempt,
              page.items.first.attempt,
            ) <=
            0) {
          throw const FormatException('Invalid quiz history page order');
        }
      }

      for (final record in page.items) {
        if (!seenEventIds.add(record.attempt.eventId)) {
          throw const FormatException('Duplicate quiz history event');
        }
        records.add(record);
        if (records.length > _maxRecords) {
          throw const VocabularyQuizHistoryTooLarge();
        }
      }

      if (!page.hasMore) {
        _requireCurrent(session);
        return VocabularyQuizHistorySnapshot._(
          ownerId: session.ownerId,
          generation: session.generation,
          records: records,
          isCurrent: () => session.isCurrent,
        );
      }

      final next = page.nextCursor!;
      final cursorKey = '${next.completedAtWire}|${next.eventId}';
      if (!seenCursors.add(cursorKey)) {
        throw const FormatException('Repeated quiz history cursor');
      }
      cursor = next;
    }

    throw const VocabularyQuizHistoryTooLarge();
  }

  CapturedReadyQuizSession _capture() {
    try {
      final session = _captureSession();
      if (session == null || !session.isCurrent) {
        throw const VocabularyQuizSessionUnavailable();
      }
      return session;
    } catch (error) {
      if (error is VocabularyQuizSessionUnavailable) rethrow;
      throw const VocabularyQuizSessionUnavailable();
    }
  }

  Future<Object?> _invoke(
    CapturedReadyQuizSession session,
    String functionName,
    Map<String, Object?> parameters,
  ) async {
    _requireCurrent(session);
    try {
      final response = await session.callRpc(functionName, parameters);
      _requireCurrent(session);
      return response;
    } catch (_) {
      _requireCurrent(session);
      throw const VocabularyQuizRepositoryFailure(
        code: 'NETWORK_UNAVAILABLE',
        messageVi: 'Không thể kết nối để đồng bộ kết quả kiểm tra.',
        retryable: true,
      );
    }
  }

  void _requireCurrent(CapturedReadyQuizSession session) {
    if (!session.isCurrent) {
      throw const VocabularyQuizSessionChanged();
    }
  }

  VocabularyQuizAttemptReceipt _parseReceipt(
    Map<String, Object?> raw,
    VocabularyQuizAttempt attempt,
  ) {
    final response = _strictObject(raw, const {
      'format_version',
      'event_id',
      'level',
      'completed_at',
      'answer_count',
      'correct_count',
    });
    final answerCount = response['answer_count'];
    final correctCount = response['correct_count'];
    if (response['format_version'] != 'nd-quiz-attempt-result-1' ||
        response['event_id'] != attempt.eventId ||
        response['level'] != attempt.level ||
        response['completed_at'] != attempt.completedAt.toIso8601String() ||
        answerCount is! int ||
        correctCount is! int ||
        answerCount != attempt.answers.length ||
        correctCount < 0 ||
        correctCount > answerCount) {
      throw const FormatException('Invalid vocabulary quiz receipt');
    }

    return VocabularyQuizAttemptReceipt(
      eventId: attempt.eventId,
      level: attempt.level,
      completedAt: attempt.completedAt,
      answerCount: answerCount,
      correctCount: correctCount,
    );
  }

  _HistoryPage _parseHistoryPage(
    Map<String, Object?> raw, {
    required String ownerId,
    required String level,
  }) {
    final page = _strictObject(raw, const {
      'format_version',
      'level',
      'items',
      'has_more',
      'next_cursor',
    });
    final rawItems = page['items'];
    final hasMore = page['has_more'];
    if (page['format_version'] != 'nd-quiz-attempt-history-1' ||
        page['level'] != level ||
        rawItems is! List ||
        rawItems.length > _pageSize ||
        hasMore is! bool) {
      throw const FormatException('Invalid vocabulary quiz history page');
    }

    final items = <OwnedVocabularyQuizAttempt>[];
    for (final value in rawItems) {
      items.add(_parseHistoryRecord(value, ownerId: ownerId, level: level));
    }
    for (var index = 1; index < items.length; index++) {
      if (_compareHistoryOrder(
            items[index - 1].attempt,
            items[index].attempt,
          ) <=
          0) {
        throw const FormatException('Invalid quiz history page order');
      }
    }

    final rawCursor = page['next_cursor'];
    final nextCursor = rawCursor == null ? null : _parseCursor(rawCursor);
    if (hasMore) {
      if (items.isEmpty || nextCursor == null) {
        throw const FormatException('Missing quiz history cursor');
      }
      final last = items.last.attempt;
      if (nextCursor.completedAt != last.completedAt ||
          nextCursor.eventId != last.eventId) {
        throw const FormatException('Invalid quiz history cursor');
      }
    } else if (nextCursor != null) {
      throw const FormatException('Unexpected quiz history cursor');
    }

    return _HistoryPage(
      items: List.unmodifiable(items),
      hasMore: hasMore,
      nextCursor: nextCursor,
    );
  }

  OwnedVocabularyQuizAttempt _parseHistoryRecord(
    Object? value, {
    required String ownerId,
    required String level,
  }) {
    final record = _strictObject(value, const {
      'event_id',
      'level',
      'completed_at',
      'answer_count',
      'correct_count',
      'answer_results',
    });
    final eventId = _requiredUuid(record['event_id']);
    final recordLevel = record['level'];
    final completedAt = _historyUtc(record['completed_at']);
    final answerCount = record['answer_count'];
    final correctCount = record['correct_count'];
    final rawAnswers = record['answer_results'];
    if (recordLevel != level ||
        answerCount is! int ||
        correctCount is! int ||
        answerCount < 1 ||
        answerCount > 10 ||
        correctCount < 0 ||
        correctCount > answerCount ||
        rawAnswers is! List ||
        rawAnswers.length != answerCount) {
      throw const FormatException('Invalid vocabulary quiz history record');
    }

    final answers = <VocabularyQuizAttemptAnswer>[];
    final seenItems = <String>{};
    var observedCorrect = 0;
    for (final rawAnswer in rawAnswers) {
      final answer = _strictObject(rawAnswer, const {
        'item_id',
        'content_version',
        'choice_ids',
        'selected_option_id',
        'correct_option_id',
        'is_correct',
      });
      final itemId = _requiredUuid(answer['item_id']);
      final contentVersion = answer['content_version'];
      final rawChoices = answer['choice_ids'];
      final selectedOptionId = answer['selected_option_id'];
      final correctOptionId = answer['correct_option_id'];
      final isCorrect = answer['is_correct'];
      if (contentVersion is! int ||
          contentVersion < 1 ||
          rawChoices is! List ||
          rawChoices.length != 4 ||
          rawChoices.any((choice) => choice is! String) ||
          selectedOptionId is! String ||
          correctOptionId is! String ||
          isCorrect is! bool) {
        throw const FormatException('Invalid vocabulary quiz history answer');
      }
      final choiceIds = rawChoices.cast<String>();
      if (choiceIds.any(
            (choice) =>
                choice.isEmpty ||
                choice != choice.trim() ||
                choice.length > 128,
          ) ||
          choiceIds.toSet().length != 4 ||
          !choiceIds.contains(selectedOptionId) ||
          !choiceIds.contains(correctOptionId) ||
          isCorrect != (selectedOptionId == correctOptionId) ||
          !seenItems.add(itemId)) {
        throw const FormatException('Invalid vocabulary quiz history answer');
      }
      if (isCorrect) observedCorrect++;
      answers.add(
        VocabularyQuizAttemptAnswer(
          itemId: itemId,
          contentVersion: contentVersion,
          choiceIds: choiceIds,
          selectedOptionId: selectedOptionId,
          serverCorrectOptionId: correctOptionId,
          serverIsCorrect: isCorrect,
        ),
      );
    }

    if (observedCorrect != correctCount) {
      throw const FormatException('Invalid vocabulary quiz history totals');
    }
    final attempt = VocabularyQuizAttempt(
      eventId: eventId,
      level: recordLevel as String,
      completedAt: completedAt,
      answers: answers,
    );
    attempt.toJson();

    return OwnedVocabularyQuizAttempt(ownerId: ownerId, attempt: attempt);
  }

  _HistoryCursor _parseCursor(Object? value) {
    final cursor = _strictObject(value, const {'completed_at', 'event_id'});
    final completedAtWire = cursor['completed_at'];
    if (completedAtWire is! String) {
      throw const FormatException('Invalid quiz history cursor');
    }
    return _HistoryCursor(
      completedAtWire: completedAtWire,
      completedAt: _historyUtc(completedAtWire),
      eventId: _requiredUuid(cursor['event_id']),
    );
  }
}

final class _HistoryPage {
  const _HistoryPage({
    required this.items,
    required this.hasMore,
    required this.nextCursor,
  });

  final List<OwnedVocabularyQuizAttempt> items;
  final bool hasMore;
  final _HistoryCursor? nextCursor;
}

final class _HistoryCursor {
  const _HistoryCursor({
    required this.completedAtWire,
    required this.completedAt,
    required this.eventId,
  });

  final String completedAtWire;
  final DateTime completedAt;
  final String eventId;
}

Map<String, Object?> _readObject(Object? value) {
  if (value is! Map) {
    throw const FormatException('Expected a quiz RPC object');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw const FormatException('Invalid quiz RPC object keys');
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}

Map<String, Object?> _strictObject(Object? value, Set<String> fields) {
  final result = _readObject(value);
  if (result.length != fields.length || !fields.every(result.containsKey)) {
    throw const FormatException('Unexpected quiz RPC fields');
  }
  return result;
}

void _throwRpcFailure(Map<String, Object?> response) {
  final rawCode = response['code'];
  if (rawCode == null) return;
  if (rawCode is! String) {
    throw const FormatException('Invalid quiz RPC error');
  }

  var code = 'INTERNAL_ERROR';
  var message = 'Không thể xử lý kết quả kiểm tra.';
  switch (rawCode) {
    case 'UNAUTHORIZED':
      code = rawCode;
      message = 'Phiên đăng nhập không hợp lệ. Hãy đăng nhập lại.';
      break;
    case 'VALIDATION_FAILURE':
      code = rawCode;
      message = 'Dữ liệu lượt kiểm tra không hợp lệ.';
      break;
    case 'NOT_FOUND':
      code = rawCode;
      message = 'Nội dung kiểm tra không còn khả dụng.';
      break;
    case 'SYNC_CONFLICT':
      code = rawCode;
      message = 'Lượt kiểm tra đã được gửi với dữ liệu khác.';
      break;
    case 'INTERNAL_ERROR':
      code = rawCode;
      message = 'Không thể xử lý kết quả kiểm tra. Hãy thử lại sau.';
      break;
  }
  throw VocabularyQuizRepositoryFailure(
    code: code,
    messageVi: message,
    retryable: code == 'INTERNAL_ERROR' && response['retryable'] == true,
  );
}

String _requiredUuid(Object? value) {
  if (value is! String) {
    throw const FormatException('Invalid quiz identity');
  }
  _requireUuid(value);
  return value;
}

void _requireUuid(String value) {
  if (!RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  ).hasMatch(value)) {
    throw const FormatException('Invalid quiz identity');
  }
}

DateTime _historyUtc(Object? value) {
  if (value is! String) {
    throw const FormatException('Invalid quiz history time');
  }
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})\.(\d{6})Z$',
  ).firstMatch(value);
  if (match == null) {
    throw const FormatException('Invalid quiz history time');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = int.parse(match.group(6)!);
  final fraction = int.parse(match.group(7)!);
  final millisecond = fraction ~/ 1000;
  final microsecond = fraction % 1000;
  if (year < 2000 || year > 2100) {
    throw const FormatException('Invalid quiz history time');
  }
  final parsed = DateTime.utc(
    year,
    month,
    day,
    hour,
    minute,
    second,
    millisecond,
    microsecond,
  );
  if (parsed.year != year ||
      parsed.month != month ||
      parsed.day != day ||
      parsed.hour != hour ||
      parsed.minute != minute ||
      parsed.second != second ||
      parsed.millisecond != millisecond ||
      parsed.microsecond != microsecond) {
    throw const FormatException('Invalid quiz history time');
  }
  return parsed;
}

int _compareHistoryOrder(
  VocabularyQuizAttempt left,
  VocabularyQuizAttempt right,
) {
  final time = left.completedAt.compareTo(right.completedAt);
  return time == 0 ? left.eventId.compareTo(right.eventId) : time;
}
