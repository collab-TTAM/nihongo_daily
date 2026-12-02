import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/grammar_quiz_provider.dart';
import '../application/vocabulary_quiz_provider.dart'
    show capturedReadyQuizSessionProvider;
import '../data/grammar_quiz_attempt_repository.dart';
import '../data/vocabulary_quiz_attempt_repository.dart'
    show CapturedReadyQuizSession;
import '../domain/grammar_quiz.dart';

/// Manual recovery for completed grammar attempts retained by the durable
/// owner-partitioned journal after an uncertain submit or application restart.
class PendingGrammarQuizAttemptsPanel extends ConsumerWidget {
  const PendingGrammarQuizAttemptsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(capturedReadyQuizSessionProvider);
    if (session == null || !session.isCurrent) {
      return const SizedBox.shrink();
    }
    return _PendingGrammarQuizAttemptsForSession(
      key: ValueKey(session.ownerId + ':' + session.generation.toString()),
      session: session,
    );
  }
}

class _PendingGrammarQuizAttemptsForSession extends ConsumerStatefulWidget {
  const _PendingGrammarQuizAttemptsForSession({
    super.key,
    required this.session,
  });

  final CapturedReadyQuizSession session;

  @override
  ConsumerState<_PendingGrammarQuizAttemptsForSession> createState() =>
      _PendingGrammarQuizAttemptsForSessionState();
}

class _PendingGrammarQuizAttemptsForSessionState
    extends ConsumerState<_PendingGrammarQuizAttemptsForSession> {
  final Set<String> _retrying = {};
  final Map<String, _PendingGrammarRetryFailure> _failures = {};
  String? _successMessage;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    if (!session.isCurrent) return const SizedBox.shrink();

    final pending = ref.watch(grammarQuizPendingAttemptsProvider);
    return pending.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      loading: () => _panel([
        const LinearProgressIndicator(key: Key('pending-grammar-quiz-loading')),
        const SizedBox(height: 8),
        const Text('Đang kiểm tra lượt ngữ pháp đang chờ…'),
      ]),
      error: (error, _) => _panel([
        Text(
          _loadErrorMessage(error),
          key: const Key('pending-grammar-quiz-load-error'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('pending-grammar-quiz-load-retry'),
          onPressed: () => ref.invalidate(grammarQuizPendingAttemptsProvider),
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

        final attempts = snapshot.attempts;
        return _panel([
          if (_successMessage != null) ...[
            Text(
              _successMessage!,
              key: const Key('pending-grammar-quiz-success'),
            ),
            const SizedBox(height: 8),
          ],
          if (attempts.isEmpty)
            const Text(
              'Không có lượt ngữ pháp đang chờ đồng bộ.',
              key: Key('pending-grammar-quiz-empty'),
            )
          else ...[
            Text(
              attempts.length.toString() + ' lượt ngữ pháp đang chờ đồng bộ',
              key: const Key('pending-grammar-quiz-count'),
            ),
            for (final attempt in attempts) ...[
              const Divider(height: 20),
              _record(context, snapshot, attempt),
            ],
          ],
        ]);
      },
    );
  }

  Widget _panel(List<Widget> children) => Card(
    key: const Key('pending-grammar-quiz-panel'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Lượt ngữ pháp đang chờ đồng bộ',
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
    GrammarQuizPendingAttemptSnapshot snapshot,
    GrammarQuizAttempt attempt,
  ) {
    final eventId = attempt.eventId;
    final failure = _failures[eventId];
    final retrying = _retrying.contains(eventId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          attempt.level + ' · ' + attempt.answers.length.toString() + ' câu',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text('Hoàn thành: ' + _formatCompletedAt(attempt.completedAt)),
        if (failure != null) ...[
          const SizedBox(height: 8),
          Text(
            failure.message,
            key: Key('pending-grammar-quiz-error-' + eventId),
          ),
        ],
        const SizedBox(height: 8),
        if (retrying)
          const LinearProgressIndicator(
            key: Key('pending-grammar-quiz-retry-progress'),
          )
        else if (failure?.retryable != false)
          OutlinedButton.icon(
            key: Key('pending-grammar-quiz-retry-' + eventId),
            onPressed: () => unawaited(_retry(snapshot, attempt)),
            icon: const Icon(Icons.sync),
            label: const Text('Đồng bộ lại'),
          ),
      ],
    );
  }

  Future<void> _retry(
    GrammarQuizPendingAttemptSnapshot snapshot,
    GrammarQuizAttempt attempt,
  ) async {
    final session = widget.session;
    final eventId = attempt.eventId;
    if (!snapshot.isCurrent ||
        !session.isCurrent ||
        snapshot.ownerId != session.ownerId ||
        snapshot.generation != session.generation) {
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
      final repository = ref.read(grammarQuizAttemptRepositoryProvider);
      if (repository == null) {
        throw const GrammarQuizAttemptSessionUnavailable();
      }
      final result = await repository.submit(attempt);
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
            'Đã đồng bộ ' +
            result.receipt.level +
            ': ' +
            result.receipt.correctCount.toString() +
            '/' +
            result.receipt.answerCount.toString() +
            ' câu đúng.';
        _failures.remove(eventId);
      });
      ref.invalidate(grammarQuizPendingAttemptsProvider);
    } on GrammarQuizAttemptSessionChanged {
      _setFailure(
        eventId,
        'Phiên đăng nhập đã thay đổi. Lượt chờ vẫn được giữ trên thiết bị.',
        retryable: false,
      );
    } on GrammarQuizAttemptSessionUnavailable {
      _setFailure(
        eventId,
        'Phiên đăng nhập không còn sẵn sàng. Lượt chờ vẫn được giữ trên thiết bị.',
        retryable: false,
      );
    } on GrammarQuizAttemptRepositoryFailure catch (error) {
      _setFailure(eventId, error.messageVi, retryable: error.retryable);
    } on Object {
      _setFailure(
        eventId,
        'Không thể xác nhận lượt ngữ pháp. Dữ liệu chờ vẫn được giữ trên thiết bị.',
        retryable: false,
      );
    } finally {
      if (mounted) {
        setState(() => _retrying.remove(eventId));
      }
    }
  }

  void _setFailure(String eventId, String message, {required bool retryable}) {
    if (!mounted) return;
    setState(() {
      _failures[eventId] = _PendingGrammarRetryFailure(
        message: message,
        retryable: retryable,
      );
    });
  }

  String _loadErrorMessage(Object error) {
    if (error is GrammarQuizAttemptRepositoryFailure) return error.messageVi;
    if (error is GrammarQuizAttemptSessionUnavailable) {
      return 'Phiên đăng nhập chưa sẵn sàng để đọc hàng đợi.';
    }
    return 'Không thể đọc hàng đợi ngữ pháp. Dữ liệu vẫn được giữ trên thiết bị.';
  }

  String _formatCompletedAt(DateTime value) {
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    final utc = value.toUtc();
    return twoDigits(utc.day) +
        '/' +
        twoDigits(utc.month) +
        '/' +
        utc.year.toString() +
        ' ' +
        twoDigits(utc.hour) +
        ':' +
        twoDigits(utc.minute) +
        ' UTC';
  }
}

class _PendingGrammarRetryFailure {
  const _PendingGrammarRetryFailure({
    required this.message,
    required this.retryable,
  });

  final String message;
  final bool retryable;
}
Formatted 1 file (1 changed) in 0.32 seconds.
