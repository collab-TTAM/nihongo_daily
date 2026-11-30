import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/vocabulary_quiz_provider.dart';
import '../data/vocabulary_quiz_attempt_repository.dart';
import '../domain/vocabulary_quiz_progress.dart';

/// Explicit recovery for attempts that were durably queued before an uncertain
/// server response. The normal app still has no default Auth/session provider.
class PendingVocabularyQuizAttemptsPanel extends ConsumerWidget {
  const PendingVocabularyQuizAttemptsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(capturedReadyQuizSessionProvider);
    if (session == null || !session.isCurrent) {
      return const SizedBox.shrink();
    }

    return _PendingVocabularyQuizAttemptsForSession(
      key: ValueKey('${session.ownerId}:${session.generation}'),
      session: session,
    );
  }
}

class _PendingVocabularyQuizAttemptsForSession extends ConsumerStatefulWidget {
  const _PendingVocabularyQuizAttemptsForSession({
    super.key,
    required this.session,
  });

  final CapturedReadyQuizSession session;

  @override
  ConsumerState<_PendingVocabularyQuizAttemptsForSession> createState() =>
      _PendingVocabularyQuizAttemptsForSessionState();
}

class _PendingVocabularyQuizAttemptsForSessionState
    extends ConsumerState<_PendingVocabularyQuizAttemptsForSession> {
  final Set<String> _retrying = {};
  final Map<String, _PendingRetryFailure> _failures = {};
  String? _successMessage;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    if (!session.isCurrent) return const SizedBox.shrink();

    final pending = ref.watch(vocabularyQuizPendingAttemptsProvider);
    return pending.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      loading: () => _panel([
        const LinearProgressIndicator(key: Key('pending-quiz-loading')),
        const SizedBox(height: 8),
        const Text('Đang kiểm tra lượt kiểm tra đang chờ…'),
      ]),
      error: (error, _) => _panel([
        Text(
          _loadErrorMessage(error),
          key: const Key('pending-quiz-load-error'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('pending-quiz-load-retry'),
          onPressed: () => ref.invalidate(vocabularyQuizPendingAttemptsProvider),
          child: const Text('Tải lại hàng đợi'),
        ),
      ]),
      data: (snapshot) {
        if (snapshot == null ||
            !snapshot.isCurrent ||
            snapshot.ownerId != session.ownerId ||
            snapshot.generation != session.generation) {
          return const SizedBox.shrink();
        }

        final records = snapshot.records;
        if (records.any((record) => record.ownerId != session.ownerId)) {
          return _panel([
            const Text(
              'Không thể xác nhận quyền sở hữu của lượt kiểm tra. '
              'Dữ liệu vẫn được giữ trên thiết bị.',
              key: Key('pending-quiz-owner-error'),
            ),
          ]);
        }

        return _panel([
          if (_successMessage != null) ...[
            Text(
              _successMessage!,
              key: const Key('pending-quiz-success'),
            ),
            const SizedBox(height: 8),
          ],
          if (records.isEmpty)
            const Text(
              'Không có lượt kiểm tra đang chờ đồng bộ.',
              key: Key('pending-quiz-empty'),
            )
          else ...[
            Text(
              '${records.length} lượt kiểm tra đang chờ đồng bộ',
              key: const Key('pending-quiz-count'),
            ),
            for (final record in records) ...[
              const Divider(height: 20),
              _record(context, snapshot, record),
            ],
          ],
        ]);
      },
    );
  }

  Widget _panel(List<Widget> children) => Card(
    key: const Key('pending-quiz-panel'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Lượt kiểm tra đang chờ đồng bộ',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );

  Widget _record(
    BuildContext context,
    VocabularyQuizPendingAttemptSnapshot snapshot,
    OwnedVocabularyQuizAttempt record,
  ) {
    final attempt = record.attempt;
    final eventId = attempt.eventId;
    final failure = _failures[eventId];
    final retrying = _retrying.contains(eventId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${attempt.level} · ${attempt.answers.length} câu',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text('Hoàn thành: ${_formatCompletedAt(attempt.completedAt)}'),
        if (failure != null) ...[
          const SizedBox(height: 8),
          Text(
            failure.message,
            key: Key('pending-quiz-error-$eventId'),
          ),
        ],
        const SizedBox(height: 8),
        if (retrying)
          const LinearProgressIndicator(
            key: Key('pending-quiz-retry-progress'),
          )
        else if (failure?.retryable != false)
          OutlinedButton.icon(
            key: Key('pending-quiz-retry-$eventId'),
            onPressed: () => unawaited(_retry(snapshot, record)),
            icon: const Icon(Icons.sync),
            label: const Text('Đồng bộ lại'),
          ),
      ],
    );
  }

  Future<void> _retry(
    VocabularyQuizPendingAttemptSnapshot snapshot,
    OwnedVocabularyQuizAttempt record,
  ) async {
    final session = widget.session;
    final eventId = record.attempt.eventId;
    if (!snapshot.isCurrent ||
        !session.isCurrent ||
        snapshot.ownerId != session.ownerId ||
        snapshot.generation != session.generation ||
        record.ownerId != session.ownerId) {
      _setFailure(
        eventId,
        'Phiên đăng nhập đã thay đổi. Hãy tải lại hàng đợi của tài khoản hiện tại.',
        retryable: false,
      );
      return;
    }
    if (_retrying.contains(eventId)) return;

    setState(() {
      _retrying.add(eventId);
      _failures.remove(eventId);
    });

    try {
      final factory = ref.read(
        vocabularyQuizAttemptRepositoryFactoryProvider,
      );
      final result = await factory(session).submit(record.attempt);
      if (!mounted) return;
      if (!snapshot.isCurrent ||
          !session.isCurrent ||
          !result.isCurrent ||
          result.ownerId != session.ownerId ||
          result.generation != session.generation) {
        _setFailure(
          eventId,
          'Phiên đăng nhập đã thay đổi. Lượt chờ vẫn được giữ trên thiết bị.',
          retryable: false,
        );
        return;
      }

      setState(() {
        _successMessage =
            'Đã đồng bộ ${result.receipt.level}: '
            '${result.receipt.correctCount}/'
            '${result.receipt.answerCount} câu đúng.';
        _failures.remove(eventId);
      });
      ref.invalidate(vocabularyQuizPendingAttemptsProvider);
    } on VocabularyQuizSessionChanged {
      _setFailure(
        eventId,
        'Phiên đăng nhập đã thay đổi. Lượt chờ vẫn được giữ trên thiết bị.',
        retryable: false,
      );
    } on VocabularyQuizSessionUnavailable {
      _setFailure(
        eventId,
        'Phiên đăng nhập không còn sẵn sàng. Lượt chờ vẫn được giữ trên thiết bị.',
        retryable: false,
      );
    } on VocabularyQuizRepositoryFailure catch (error) {
      _setFailure(eventId, error.messageVi, retryable: error.retryable);
    } catch (_) {
      _setFailure(
        eventId,
        'Không thể xác nhận lượt kiểm tra. Dữ liệu chờ vẫn được giữ trên thiết bị.',
        retryable: false,
      );
    } finally {
      if (mounted) {
        setState(() => _retrying.remove(eventId));
      }
    }
  }

  void _setFailure(
    String eventId,
    String message, {
    required bool retryable,
  }) {
    if (!mounted) return;
    setState(() {
      _failures[eventId] = _PendingRetryFailure(
        message: message,
        retryable: retryable,
      );
    });
  }

  String _loadErrorMessage(Object error) {
    if (error is VocabularyQuizRepositoryFailure) return error.messageVi;
    if (error is VocabularyQuizSessionUnavailable) {
      return 'Phiên đăng nhập chưa sẵn sàng để đọc hàng đợi.';
    }
    return 'Không thể đọc hàng đợi kiểm tra. Dữ liệu vẫn được giữ trên thiết bị.';
  }

  String _formatCompletedAt(DateTime value) {
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    final utc = value.toUtc();
    return '${twoDigits(utc.day)}/${twoDigits(utc.month)}/${utc.year} '
        '${twoDigits(utc.hour)}:${twoDigits(utc.minute)} UTC';
  }
}

class _PendingRetryFailure {
  const _PendingRetryFailure({
    required this.message,
    required this.retryable,
  });

  final String message;
  final bool retryable;
}
