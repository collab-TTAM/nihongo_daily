import 'vocabulary_quiz_attempt_repository.dart'
    show CapturedReadyQuizSession;

final class GrammarQuizHistoryRepositoryFailure implements Exception {
  const GrammarQuizHistoryRepositoryFailure({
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

final class GrammarQuizHistorySessionUnavailable implements Exception {
  const GrammarQuizHistorySessionUnavailable();

  @override
  String toString() => 'Chưa có phiên đăng nhập sẵn sàng.';
}

final class GrammarQuizHistorySessionChanged implements Exception {
  const GrammarQuizHistorySessionChanged();

  @override
  String toString() => 'Phiên đăng nhập đã thay đổi. Hãy tải lại dữ liệu.';
}

final class GrammarQuizHistoryTooLarge implements Exception {
  const GrammarQuizHistoryTooLarge();

  @override
  String toString() => 'Lịch sử ngữ pháp quá lớn để tải an toàn trong một lần.';
}

final class GrammarQuizHistoryAnswer {
  GrammarQuizHistoryAnswer({
    required this.itemId,
    required this.contentVersion,
    required List<String> choiceIds,
    required List<int> choiceVersions,
    required this.selectedOptionId,
    required this.correctOptionId,
    required this.isCorrect,
  }) : choiceIds = List.unmodifiable(choiceIds),
       choiceVersions = List.unmodifiable(choiceVersions);

  final String itemId;
  final int contentVersion;
  final List<String> choiceIds;
  final List<int> choiceVersions;
  final String selectedOptionId;
  final String correctOptionId;
  final bool isCorrect;
}

final class GrammarQuizHistoryRecord {
  GrammarQuizHistoryRecord({
    required this.eventId,
    required this.level,
    required this.completedAt,
    required this.completedAtWire,
    required this.answerCount,
    required this.correctCount,
    required List<GrammarQuizHistoryAnswer> answers,
  }) : answers = List.unmodifiable(answers);

  final String eventId;
  final String level;
  final DateTime completedAt;
  final String completedAtWire;
  final int answerCount;
  final int correctCount;
  final List<GrammarQuizHistoryAnswer> answers;
}

final class GrammarQuizHistorySnapshot {
  GrammarQuizHistorySnapshot._({
    required this.ownerId,
    required this.generation,
    required this.level,
    required List<GrammarQuizHistoryRecord> records,
    required bool Function() isCurrent,
  }) : records = List.unmodifiable(records),
       _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final String level;
  final List<GrammarQuizHistoryRecord> records;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

abstract interface class GrammarQuizHistoryRepository {
  Future<GrammarQuizHistorySnapshot> loadAllHistory(String level);
}

/// Read-only adapter for the owner-derived grammar history RPC.
///
/// The caller supplies only a short-lived ready-session capability. This
/// repository accepts no URL, publishable key, user ID or token.
final class CapturedGrammarQuizHistoryRepository
    implements GrammarQuizHistoryRepository {
  CapturedGrammarQuizHistoryRepository({
    required CapturedReadyQuizSession? Function() captureSession,
  }) : _captureSession = captureSession;

  static const pageSize = 100;
  static const maxPages = 100;
  static const maxRecords = 10000;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );
  static final _utcTimestamp = RegExp(
    r'^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{6}Z$',
  );

  final CapturedReadyQuizSession? Function() _captureSession;

  @override
  Future<GrammarQuizHistorySnapshot> loadAllHistory(String level) async {
    if (level != 'N5' && level != 'N4') {
      throw const FormatException('Unsupported grammar history level');
    }

    final session = _capture();
    final records = <GrammarQuizHistoryRecord>[];
    final seenEventIds = <String>{};
    final seenCursors = <String>{};
    _HistoryCursor? cursor;

    for (var pageIndex = 0; pageIndex < maxPages; pageIndex++) {
      final raw = await _invoke(session, {
        'p_level': level,
        'p_before_completed_at': cursor?.completedAtWire,
        'p_before_event_id': cursor?.eventId,
        'p_limit': pageSize,
      });
      final response = _readObject(raw);
      _throwRpcFailure(response);
      final page = _parsePage(response, level: level);

      if (records.isNotEmpty && page.items.isNotEmpty) {
        if (_compareHistoryOrder(records.last, page.items.first) <= 0) {
          throw const FormatException('Invalid grammar history page order');
        }
      }

      for (final record in page.items) {
        if (!seenEventIds.add(record.eventId)) {
          throw const FormatException('Duplicate grammar history event');
        }
        records.add(record);
        if (records.length > maxRecords) {
          throw const GrammarQuizHistoryTooLarge();
        }
      }

      if (!page.hasMore) {
        _requireCurrent(session);
        return GrammarQuizHistorySnapshot._(
          ownerId: session.ownerId,
          generation: session.generation,
          level: level,
          records: records,
          isCurrent: () => session.isCurrent,
        );
      }

      final next = page.nextCursor!;
      final cursorKey = next.completedAtWire + '|' + next.eventId;
      if (!seenCursors.add(cursorKey)) {
        throw const FormatException('Repeated grammar history cursor');
      }
      cursor = next;
    }

    throw const GrammarQuizHistoryTooLarge();
  }

  CapturedReadyQuizSession _capture() {
    try {
      final session = _captureSession();
      if (session == null || !session.isCurrent) {
        throw const GrammarQuizHistorySessionUnavailable();
      }
      return session;
    } on GrammarQuizHistorySessionUnavailable {
      rethrow;
    } on Object {
      throw const GrammarQuizHistorySessionUnavailable();
    }
  }

  Future<Object?> _invoke(
    CapturedReadyQuizSession session,
    Map<String, Object?> parameters,
  ) async {
    _requireCurrent(session);
    try {
      final response = await session.callRpc(
        'get_grammar_quiz_attempt_history',
        parameters,
      );
      _requireCurrent(session);
      return response;
    } on GrammarQuizHistorySessionChanged {
      rethrow;
    } on Object {
      _requireCurrent(session);
      throw const GrammarQuizHistoryRepositoryFailure(
        code: 'NETWORK_UNAVAILABLE',
        messageVi: 'Không thể kết nối để tải lịch sử ngữ pháp.',
        retryable: true,
      );
    }
  }

  void _requireCurrent(CapturedReadyQuizSession session) {
    if (!session.isCurrent) {
      throw const GrammarQuizHistorySessionChanged();
    }
  }

  _HistoryPage _parsePage(
    Map<String, Object?> raw, {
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
    if (page['format_version'] != 'nd-grammar-quiz-attempt-history-1' ||
        page['level'] != level ||
        rawItems is! List ||
        rawItems.length > pageSize ||
        hasMore is! bool ||
        (hasMore && rawItems.length != pageSize)) {
      throw const FormatException('Invalid grammar history page');
    }

    final items = <GrammarQuizHistoryRecord>[
      for (final value in rawItems) _parseRecord(value, level: level),
    ];
    for (var index = 1; index < items.length; index++) {
      if (_compareHistoryOrder(items[index - 1], items[index]) <= 0) {
        throw const FormatException('Invalid grammar history page order');
      }
    }

    final rawCursor = page['next_cursor'];
    final nextCursor = rawCursor == null ? null : _parseCursor(rawCursor);
    if (hasMore) {
      if (items.isEmpty || nextCursor == null) {
        throw const FormatException('Missing grammar history cursor');
      }
      final last = items.last;
      if (nextCursor.completedAtWire != last.completedAtWire ||
          nextCursor.eventId != last.eventId) {
        throw const FormatException('Invalid grammar history cursor');
      }
    } else if (nextCursor != null) {
      throw const FormatException('Unexpected grammar history cursor');
    }

    return _HistoryPage(
      items: List.unmodifiable(items),
      hasMore: hasMore,
      nextCursor: nextCursor,
    );
  }

  GrammarQuizHistoryRecord _parseRecord(
    Object? value, {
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
    final completedAtWire = record['completed_at'];
    final completedAt = _historyUtc(completedAtWire);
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
      throw const FormatException('Invalid grammar history record');
    }

    final answers = <GrammarQuizHistoryAnswer>[];
    final seenItems = <String>{};
    var observedCorrect = 0;
    for (final rawAnswer in rawAnswers) {
      final answer = _strictObject(rawAnswer, const {
        'item_id',
        'content_version',
        'choice_ids',
        'choice_versions',
        'selected_option_id',
        'correct_option_id',
        'is_correct',
      });
      final itemId = _requiredUuid(answer['item_id']);
      final contentVersion = answer['content_version'];
      final rawChoices = answer['choice_ids'];
      final rawVersions = answer['choice_versions'];
      final selectedOptionId = _requiredUuid(answer['selected_option_id']);
      final correctOptionId = _requiredUuid(answer['correct_option_id']);
      final isCorrect = answer['is_correct'];
      if (contentVersion is! int ||
          contentVersion < 1 ||
          rawChoices is! List ||
          rawChoices.length != 4 ||
          rawChoices.any((choice) => choice is! String) ||
          rawVersions is! List ||
          rawVersions.length != 4 ||
          rawVersions.any((version) => version is! int || version < 1) ||
          isCorrect is! bool) {
        throw const FormatException('Invalid grammar history answer');
      }

      final choiceIds = [
        for (final choice in rawChoices) _requiredUuid(choice),
      ];
      final choiceVersions = rawVersions.cast<int>();
      final correctIndex = choiceIds.indexOf(correctOptionId);
      if (choiceIds.toSet().length != 4 ||
          !choiceIds.contains(selectedOptionId) ||
          correctOptionId != itemId ||
          correctIndex < 0 ||
          choiceVersions[correctIndex] != contentVersion ||
          isCorrect != (selectedOptionId == correctOptionId) ||
          !seenItems.add(itemId)) {
        throw const FormatException('Invalid grammar history answer');
      }

      if (isCorrect) observedCorrect++;
      answers.add(
        GrammarQuizHistoryAnswer(
          itemId: itemId,
          contentVersion: contentVersion,
          choiceIds: choiceIds,
          choiceVersions: choiceVersions,
          selectedOptionId: selectedOptionId,
          correctOptionId: correctOptionId,
          isCorrect: isCorrect,
        ),
      );
    }

    if (observedCorrect != correctCount) {
      throw const FormatException('Invalid grammar history totals');
    }

    return GrammarQuizHistoryRecord(
      eventId: eventId,
      level: level,
      completedAt: completedAt,
      completedAtWire: completedAtWire as String,
      answerCount: answerCount,
      correctCount: correctCount,
      answers: answers,
    );
  }

  _HistoryCursor _parseCursor(Object? value) {
    final cursor = _strictObject(value, const {'completed_at', 'event_id'});
    final completedAtWire = cursor['completed_at'];
    if (completedAtWire is! String) {
      throw const FormatException('Invalid grammar history cursor');
    }
    _historyUtc(completedAtWire);
    return _HistoryCursor(
      completedAtWire: completedAtWire,
      eventId: _requiredUuid(cursor['event_id']),
    );
  }

  String _requiredUuid(Object? value) {
    if (value is! String || !_uuid.hasMatch(value)) {
      throw const FormatException('Invalid grammar history UUID');
    }
    return value;
  }

  DateTime _historyUtc(Object? value) {
    if (value is! String || !_utcTimestamp.hasMatch(value)) {
      throw const FormatException('Invalid grammar history timestamp');
    }
    final parsed = DateTime.parse(value);
    if (!parsed.isUtc || parsed.year < 2000 || parsed.year > 2100) {
      throw const FormatException('Invalid grammar history timestamp');
    }
    return parsed;
  }
}

final class _HistoryCursor {
  const _HistoryCursor({
    required this.completedAtWire,
    required this.eventId,
  });

  final String completedAtWire;
  final String eventId;
}

final class _HistoryPage {
  const _HistoryPage({
    required this.items,
    required this.hasMore,
    required this.nextCursor,
  });

  final List<GrammarQuizHistoryRecord> items;
  final bool hasMore;
  final _HistoryCursor? nextCursor;
}

int _compareHistoryOrder(
  GrammarQuizHistoryRecord left,
  GrammarQuizHistoryRecord right,
) {
  final time = left.completedAt.compareTo(right.completedAt);
  return time == 0 ? left.eventId.compareTo(right.eventId) : time;
}

void _throwRpcFailure(Map<String, Object?> response) {
  if (!response.containsKey('code')) return;
  final error = _strictObject(response, const {
    'code',
    'message_vi',
    'retryable',
  });
  final rawCode = error['code'];
  final rawMessage = error['message_vi'];
  final rawRetryable = error['retryable'];
  if (rawCode is! String ||
      rawMessage is! String ||
      rawMessage.isEmpty ||
      rawMessage.length > 512 ||
      rawRetryable is! bool) {
    throw const FormatException('Invalid grammar history RPC error');
  }

  var code = 'INTERNAL_ERROR';
  var message = 'Không thể tải lịch sử ngữ pháp. Hãy thử lại sau.';
  switch (rawCode) {
    case 'UNAUTHORIZED':
      code = rawCode;
      message = 'Phiên đăng nhập không hợp lệ. Hãy đăng nhập lại.';
      break;
    case 'VALIDATION_FAILURE':
      code = rawCode;
      message = 'Tham số lịch sử ngữ pháp không hợp lệ.';
      break;
    case 'NOT_FOUND':
      code = rawCode;
      message = 'Lịch sử ngữ pháp không còn khả dụng.';
      break;
    case 'SYNC_CONFLICT':
      code = rawCode;
      message = 'Con trỏ lịch sử ngữ pháp đã thay đổi. Hãy tải lại.';
      break;
    case 'NETWORK_UNAVAILABLE':
      code = rawCode;
      message = 'Không thể kết nối để tải lịch sử ngữ pháp.';
      break;
    case 'RATE_LIMITED':
      code = rawCode;
      message = 'Máy chủ đang bận. Hãy thử tải lại sau.';
      break;
    case 'PROVIDER_UNAVAILABLE':
      code = rawCode;
      message = 'Dịch vụ lịch sử ngữ pháp tạm thời không khả dụng.';
      break;
    case 'INTERNAL_ERROR':
      code = rawCode;
      break;
  }

  final retryable =
      rawRetryable &&
      const {
        'NETWORK_UNAVAILABLE',
        'RATE_LIMITED',
        'PROVIDER_UNAVAILABLE',
        'INTERNAL_ERROR',
      }.contains(code);
  throw GrammarQuizHistoryRepositoryFailure(
    code: code,
    messageVi: message,
    retryable: retryable,
  );
}

Map<String, Object?> _readObject(Object? value) {
  if (value is! Map) {
    throw const FormatException('Expected a grammar history RPC object');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw const FormatException('Invalid grammar history RPC object keys');
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}

Map<String, Object?> _strictObject(Object? value, Set<String> fields) {
  final result = _readObject(value);
  if (result.length != fields.length || !fields.every(result.containsKey)) {
    throw const FormatException('Invalid grammar history RPC fields');
  }
  return result;
}
