import '../domain/grammar_quiz.dart';
import 'grammar_quiz_attempt_journal.dart';
import 'vocabulary_quiz_attempt_repository.dart' show CapturedReadyQuizSession;

/// A safe, owner-scoped failure. Raw RPC and transport details never escape.
final class GrammarQuizAttemptRepositoryFailure implements Exception {
  const GrammarQuizAttemptRepositoryFailure({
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

final class GrammarQuizAttemptSessionUnavailable implements Exception {
  const GrammarQuizAttemptSessionUnavailable();

  @override
  String toString() => 'Chưa có phiên đăng nhập sẵn sàng.';
}

final class GrammarQuizAttemptSessionChanged implements Exception {
  const GrammarQuizAttemptSessionChanged();

  @override
  String toString() => 'Phiên đăng nhập đã thay đổi. Hãy tải lại dữ liệu.';
}

final class GrammarQuizAttemptReceipt {
  const GrammarQuizAttemptReceipt({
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

final class OwnedGrammarQuizAttemptReceipt {
  const OwnedGrammarQuizAttemptReceipt._({
    required this.ownerId,
    required this.generation,
    required this.receipt,
    required bool Function() isCurrent,
  }) : _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final GrammarQuizAttemptReceipt receipt;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

final class GrammarQuizPendingAttemptSnapshot {
  GrammarQuizPendingAttemptSnapshot._({
    required this.ownerId,
    required this.generation,
    required List<GrammarQuizAttempt> attempts,
    required bool Function() isCurrent,
  }) : attempts = List.unmodifiable(attempts),
       _isCurrent = isCurrent;

  final String ownerId;
  final int generation;
  final List<GrammarQuizAttempt> attempts;
  final bool Function() _isCurrent;

  bool get isCurrent {
    try {
      return _isCurrent();
    } catch (_) {
      return false;
    }
  }
}

abstract interface class GrammarQuizAttemptRepository {
  Future<OwnedGrammarQuizAttemptReceipt> submit(GrammarQuizAttempt attempt);
  Future<GrammarQuizPendingAttemptSnapshot> loadPendingAttempts();
  Future<void> close();
}

/// Typed adapter over the owner-derived submit_grammar_quiz_attempt RPC.
///
/// The caller supplies a short-lived capability from its ready-session owner.
/// This class accepts no project URL/key, user ID, Auth object or token.
final class CapturedGrammarQuizAttemptRepository
    implements GrammarQuizAttemptRepository {
  CapturedGrammarQuizAttemptRepository({
    required CapturedReadyQuizSession? Function() captureSession,
    required GrammarQuizAttemptJournal journal,
  }) : _captureSession = captureSession,
       _journal = journal;

  final CapturedReadyQuizSession? Function() _captureSession;
  final GrammarQuizAttemptJournal _journal;

  @override
  Future<OwnedGrammarQuizAttemptReceipt> submit(
    GrammarQuizAttempt attempt,
  ) async {
    final request = attempt.toJson();
    final session = _capture();
    try {
      await _journal.enqueue(session.ownerId, attempt);
    } on GrammarQuizJournalFailure catch (error) {
      throw _journalFailure(error);
    }
    _requireCurrent(session);

    final raw = await _invoke(session, {'p_request': request});
    final response = _readObject(raw);
    _throwRpcFailure(response);
    final receipt = _parseReceipt(response, attempt, request);
    _requireCurrent(session);

    try {
      await _journal.acknowledge(session.ownerId, attempt.eventId);
    } on GrammarQuizJournalFailure catch (error) {
      throw _journalFailure(error, afterReceipt: true);
    }
    _requireCurrent(session);

    return OwnedGrammarQuizAttemptReceipt._(
      ownerId: session.ownerId,
      generation: session.generation,
      receipt: receipt,
      isCurrent: () => session.isCurrent,
    );
  }

  @override
  Future<GrammarQuizPendingAttemptSnapshot> loadPendingAttempts() async {
    final session = _capture();
    try {
      final attempts = await _journal.loadPending(session.ownerId);
      _requireCurrent(session);
      return GrammarQuizPendingAttemptSnapshot._(
        ownerId: session.ownerId,
        generation: session.generation,
        attempts: attempts,
        isCurrent: () => session.isCurrent,
      );
    } on GrammarQuizJournalFailure catch (error) {
      throw _journalFailure(error);
    }
  }

  GrammarQuizAttemptRepositoryFailure _journalFailure(
    GrammarQuizJournalFailure error, {
    bool afterReceipt = false,
  }) {
    switch (error.code) {
      case GrammarQuizJournalError.conflict:
        return const GrammarQuizAttemptRepositoryFailure(
          code: 'SYNC_CONFLICT',
          messageVi:
              'Mã lượt luyện ngữ pháp đã tồn tại với dữ liệu khác. Bản chờ được giữ nguyên.',
          retryable: false,
        );
      case GrammarQuizJournalError.full:
        return const GrammarQuizAttemptRepositoryFailure(
          code: 'LOCAL_STORAGE_FULL',
          messageVi:
              'Hàng đợi luyện ngữ pháp trên thiết bị đã đầy. Chưa gửi lượt mới.',
          retryable: false,
        );
      case GrammarQuizJournalError.corrupt:
        return GrammarQuizAttemptRepositoryFailure(
          code: 'LOCAL_STORAGE_CORRUPT',
          messageVi: afterReceipt
              ? 'Máy chủ đã xác nhận kết quả, nhưng dữ liệu chờ trên thiết bị bị lỗi.'
              : 'Dữ liệu luyện ngữ pháp chờ trên thiết bị không hợp lệ; kết quả chưa được gửi.',
          retryable: false,
        );
      case GrammarQuizJournalError.unavailable:
        return GrammarQuizAttemptRepositoryFailure(
          code: 'LOCAL_STORAGE_UNAVAILABLE',
          messageVi: afterReceipt
              ? 'Máy chủ đã xác nhận nhưng hàng đợi trên thiết bị chưa thể cập nhật.'
              : 'Không thể lưu kết quả luyện ngữ pháp an toàn trên thiết bị.',
          retryable: true,
        );
    }
  }

  @override
  Future<void> close() => _journal.close();

  CapturedReadyQuizSession _capture() {
    try {
      final session = _captureSession();
      if (session == null || !session.isCurrent) {
        throw const GrammarQuizAttemptSessionUnavailable();
      }
      return session;
    } on GrammarQuizAttemptSessionUnavailable {
      rethrow;
    } on Object {
      throw const GrammarQuizAttemptSessionUnavailable();
    }
  }

  Future<Object?> _invoke(
    CapturedReadyQuizSession session,
    Map<String, Object?> parameters,
  ) async {
    _requireCurrent(session);
    try {
      final response = await session.callRpc(
        'submit_grammar_quiz_attempt',
        parameters,
      );
      _requireCurrent(session);
      return response;
    } on GrammarQuizAttemptSessionChanged {
      rethrow;
    } on Object {
      _requireCurrent(session);
      throw const GrammarQuizAttemptRepositoryFailure(
        code: 'NETWORK_UNAVAILABLE',
        messageVi: 'Không thể kết nối để lưu kết quả luyện ngữ pháp.',
        retryable: true,
      );
    }
  }

  void _requireCurrent(CapturedReadyQuizSession session) {
    if (!session.isCurrent) {
      throw const GrammarQuizAttemptSessionChanged();
    }
  }

  GrammarQuizAttemptReceipt _parseReceipt(
    Map<String, Object?> raw,
    GrammarQuizAttempt attempt,
    Map<String, Object> request,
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
    if (response['format_version'] != 'nd-grammar-quiz-attempt-result-1' ||
        response['event_id'] != attempt.eventId ||
        response['level'] != attempt.level ||
        response['completed_at'] != request['completed_at'] ||
        answerCount is! int ||
        correctCount is! int ||
        answerCount != attempt.answers.length ||
        correctCount < 0 ||
        correctCount > answerCount) {
      throw const FormatException('Invalid grammar quiz receipt');
    }

    return GrammarQuizAttemptReceipt(
      eventId: attempt.eventId,
      level: attempt.level,
      completedAt: attempt.completedAt,
      answerCount: answerCount,
      correctCount: correctCount,
    );
  }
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
    throw const FormatException('Invalid grammar quiz RPC error');
  }

  var code = 'INTERNAL_ERROR';
  var message = 'Không thể lưu kết quả luyện ngữ pháp. Hãy thử lại sau.';
  switch (rawCode) {
    case 'UNAUTHORIZED':
      code = rawCode;
      message = 'Phiên đăng nhập không hợp lệ. Hãy đăng nhập lại.';
      break;
    case 'VALIDATION_FAILURE':
      code = rawCode;
      message = 'Dữ liệu lượt luyện ngữ pháp không hợp lệ.';
      break;
    case 'NOT_FOUND':
      code = rawCode;
      message = 'Mẫu câu không còn khả dụng.';
      break;
    case 'SYNC_CONFLICT':
      code = rawCode;
      message = 'Lượt luyện ngữ pháp đã được gửi với dữ liệu khác.';
      break;
    case 'NETWORK_UNAVAILABLE':
      code = rawCode;
      message = 'Không thể kết nối để lưu kết quả luyện ngữ pháp.';
      break;
    case 'RATE_LIMITED':
      code = rawCode;
      message = 'Máy chủ đang bận. Hãy thử lại sau.';
      break;
    case 'PROVIDER_UNAVAILABLE':
      code = rawCode;
      message = 'Dịch vụ lưu kết quả tạm thời không khả dụng.';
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
  throw GrammarQuizAttemptRepositoryFailure(
    code: code,
    messageVi: message,
    retryable: retryable,
  );
}

Map<String, Object?> _readObject(Object? value) {
  if (value is! Map) {
    throw const FormatException('Expected a grammar quiz RPC object');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw const FormatException('Invalid grammar quiz RPC object keys');
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}

Map<String, Object?> _strictObject(Object? value, Set<String> fields) {
  final result = _readObject(value);
  if (result.length != fields.length || !fields.every(result.containsKey)) {
    throw const FormatException('Invalid grammar quiz RPC fields');
  }
  return result;
}
Formatted 1 file (1 changed) in 0.32 seconds.
